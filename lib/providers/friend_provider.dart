import 'dart:async';
import 'package:flutter/material.dart';
import '../core/services/friend_service.dart';
import '../models/friend_request_model.dart';
import '../models/user_model.dart';

class FriendProvider extends ChangeNotifier {
  final FriendService _friendService = FriendService();

  List<UserModel> _friends = [];
  List<FriendRequestModel> _pendingRequests = [];
  List<UserModel> _searchResults = [];
  Set<String> _sentRequestUserIds = {}; // Track users we've sent requests to
  bool _isLoading = false;
  bool _isSearching = false;
  String? _error;
  StreamSubscription<List<FriendRequestModel>>? _requestsSubscription;

  List<UserModel> get friends => _friends;
  List<FriendRequestModel> get pendingRequests => _pendingRequests;
  List<UserModel> get searchResults => _searchResults;
  Set<String> get sentRequestUserIds => _sentRequestUserIds;
  bool get isLoading => _isLoading;
  bool get isSearching => _isSearching;
  String? get error => _error;

  bool hasSentRequestTo(String userId) => _sentRequestUserIds.contains(userId);

  void listenToRequests(String userId) {
    _requestsSubscription?.cancel();
    _requestsSubscription = _friendService
        .getPendingRequestsStream(userId)
        .listen((requests) {
          _pendingRequests = requests;
          notifyListeners();
        });
  }

  Future<void> loadFriends(List<String> friendIds) async {
    print('loadFriends called with friendIds: $friendIds');

    if (friendIds.isEmpty) {
      print('friendIds is empty, returning');
      _friends = [];
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      _friends = await _friendService.getFriends(friendIds);
      print('Loaded ${_friends.length} friends');
    } catch (e) {
      print('Error loading friends: $e');
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> searchUsers(String query, String currentUserId) async {
    if (query.isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    _isSearching = true;
    notifyListeners();

    try {
      _searchResults = await _friendService.searchUsers(query, currentUserId);
    } catch (e) {
      _error = e.toString();
    }

    _isSearching = false;
    notifyListeners();
  }

  Future<bool> sendRequest(UserModel fromUser, String toUserId) async {
    try {
      final success = await _friendService.sendFriendRequest(
        fromUser: fromUser,
        toUserId: toUserId,
      );
      if (success) {
        // Track that we sent a request to this user
        _sentRequestUserIds.add(toUserId);
        // Remove from search results
        _searchResults.removeWhere((user) => user.uid == toUserId);
        notifyListeners();
      }
      return success;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> acceptRequest(String requestId) async {
    try {
      return await _friendService.acceptFriendRequest(requestId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> rejectRequest(String requestId) async {
    try {
      return await _friendService.rejectFriendRequest(requestId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeFriend(String userId, String friendId) async {
    try {
      final success = await _friendService.removeFriend(userId, friendId);
      if (success) {
        _friends.removeWhere((f) => f.uid == friendId);
        notifyListeners();
      }
      return success;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearSearch() {
    _searchResults = [];
    // Note: Don't clear _sentRequestUserIds here to persist across searches
    notifyListeners();
  }

  void clearSentRequests() {
    _sentRequestUserIds = {};
    notifyListeners();
  }

  void stopListening() {
    _requestsSubscription?.cancel();
  }

  @override
  void dispose() {
    stopListening();
    super.dispose();
  }
}
