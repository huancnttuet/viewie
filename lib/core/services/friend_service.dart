import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/friend_request_model.dart';
import '../../models/user_model.dart';
import '../constants/app_constants.dart';

class FriendService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Send a friend request
  Future<bool> sendFriendRequest({
    required UserModel fromUser,
    required String toUserId,
  }) async {
    try {
      // Check if already friends
      final toUserDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(toUserId)
          .get();

      if (!toUserDoc.exists) {
        throw Exception('User not found');
      }

      final toUser = UserModel.fromFirestore(toUserDoc);
      if (toUser.friendIds.contains(fromUser.uid)) {
        throw Exception('Already friends');
      }

      // Check friend limit
      if (fromUser.friendIds.length >= AppConstants.maxFriendsCount) {
        throw Exception('Friend limit reached');
      }

      // Check if request already exists (from me to them)
      final existingRequest = await _firestore
          .collection(AppConstants.friendRequestsCollection)
          .where('fromUserId', isEqualTo: fromUser.uid)
          .where('toUserId', isEqualTo: toUserId)
          .get();

      // Check for any pending or accepted request
      for (final doc in existingRequest.docs) {
        final status = doc.data()['status'] as String?;
        if (status == FriendRequestStatus.pending.name) {
          throw Exception('Request already sent');
        }
        if (status == FriendRequestStatus.accepted.name) {
          throw Exception('Already friends');
        }
      }

      // Check if they already sent us a request (reverse direction)
      final reverseRequest = await _firestore
          .collection(AppConstants.friendRequestsCollection)
          .where('fromUserId', isEqualTo: toUserId)
          .where('toUserId', isEqualTo: fromUser.uid)
          .get();

      for (final doc in reverseRequest.docs) {
        final status = doc.data()['status'] as String?;
        if (status == FriendRequestStatus.pending.name) {
          throw Exception(
            'They already sent you a request. Check your pending requests!',
          );
        }
        if (status == FriendRequestStatus.accepted.name) {
          throw Exception('Already friends');
        }
      }

      // Create friend request
      final request = FriendRequestModel(
        id: '',
        fromUserId: fromUser.uid,
        fromUserName: fromUser.displayName,
        fromUserPhotoUrl: fromUser.photoUrl,
        toUserId: toUserId,
        status: FriendRequestStatus.pending,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection(AppConstants.friendRequestsCollection)
          .add(request.toFirestore());

      return true;
    } catch (e) {
      print('Error sending friend request: $e');
      return false;
    }
  }

  /// Accept a friend request
  Future<bool> acceptFriendRequest(String requestId) async {
    try {
      print('acceptFriendRequest: requestId = $requestId');

      final requestDoc = await _firestore
          .collection(AppConstants.friendRequestsCollection)
          .doc(requestId)
          .get();

      if (!requestDoc.exists) {
        print('acceptFriendRequest: Request not found');
        throw Exception('Request not found');
      }

      final request = FriendRequestModel.fromFirestore(requestDoc);
      print(
        'acceptFriendRequest: fromUserId=${request.fromUserId}, toUserId=${request.toUserId}',
      );

      // Update request status
      await _firestore
          .collection(AppConstants.friendRequestsCollection)
          .doc(requestId)
          .update({
            'status': FriendRequestStatus.accepted.name,
            'respondedAt': Timestamp.now(),
          });
      print('acceptFriendRequest: Updated request status to accepted');

      // Add each user to the other's friend list
      final batch = _firestore.batch();

      batch.update(
        _firestore
            .collection(AppConstants.usersCollection)
            .doc(request.fromUserId),
        {
          'friendIds': FieldValue.arrayUnion([request.toUserId]),
        },
      );

      batch.update(
        _firestore
            .collection(AppConstants.usersCollection)
            .doc(request.toUserId),
        {
          'friendIds': FieldValue.arrayUnion([request.fromUserId]),
        },
      );

      await batch.commit();
      print(
        'acceptFriendRequest: Batch commit successful - friendIds updated for both users',
      );

      return true;
    } catch (e) {
      print('Error accepting friend request: $e');
      return false;
    }
  }

  /// Reject a friend request
  Future<bool> rejectFriendRequest(String requestId) async {
    try {
      await _firestore
          .collection(AppConstants.friendRequestsCollection)
          .doc(requestId)
          .update({
            'status': FriendRequestStatus.rejected.name,
            'respondedAt': Timestamp.now(),
          });

      return true;
    } catch (e) {
      print('Error rejecting friend request: $e');
      return false;
    }
  }

  /// Get pending friend requests for a user
  Stream<List<FriendRequestModel>> getPendingRequestsStream(String userId) {
    return _firestore
        .collection(AppConstants.friendRequestsCollection)
        .where('toUserId', isEqualTo: userId)
        .where('status', isEqualTo: FriendRequestStatus.pending.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => FriendRequestModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Get friends list
  Future<List<UserModel>> getFriends(List<String> friendIds) async {
    if (friendIds.isEmpty) return [];

    // Firestore whereIn has a limit of 10, so we need to batch
    final friends = <UserModel>[];
    final batches = <List<String>>[];

    for (var i = 0; i < friendIds.length; i += 10) {
      batches.add(
        friendIds.sublist(
          i,
          i + 10 > friendIds.length ? friendIds.length : i + 10,
        ),
      );
    }

    for (final batch in batches) {
      final snapshot = await _firestore
          .collection(AppConstants.usersCollection)
          .where(FieldPath.documentId, whereIn: batch)
          .get();

      friends.addAll(snapshot.docs.map((doc) => UserModel.fromFirestore(doc)));
    }

    return friends;
  }

  /// Remove a friend
  Future<bool> removeFriend(String userId, String friendId) async {
    try {
      final batch = _firestore.batch();

      batch.update(
        _firestore.collection(AppConstants.usersCollection).doc(userId),
        {
          'friendIds': FieldValue.arrayRemove([friendId]),
        },
      );

      batch.update(
        _firestore.collection(AppConstants.usersCollection).doc(friendId),
        {
          'friendIds': FieldValue.arrayRemove([userId]),
        },
      );

      await batch.commit();

      return true;
    } catch (e) {
      print('Error removing friend: $e');
      return false;
    }
  }

  /// Search users by email or name
  Future<List<UserModel>> searchUsers(
    String query,
    String currentUserId,
  ) async {
    final results = <UserModel>[];

    // Search by email (exact match)
    final emailQuery = await _firestore
        .collection(AppConstants.usersCollection)
        .where('email', isEqualTo: query.toLowerCase())
        .get();

    for (final doc in emailQuery.docs) {
      if (doc.id != currentUserId) {
        results.add(UserModel.fromFirestore(doc));
      }
    }

    // Search by display name (prefix match) - requires composite index
    final nameQuery = await _firestore
        .collection(AppConstants.usersCollection)
        .where('displayName', isGreaterThanOrEqualTo: query)
        .where('displayName', isLessThanOrEqualTo: '$query\uf8ff')
        .limit(20)
        .get();

    for (final doc in nameQuery.docs) {
      if (doc.id != currentUserId && !results.any((u) => u.uid == doc.id)) {
        results.add(UserModel.fromFirestore(doc));
      }
    }

    return results;
  }
}
