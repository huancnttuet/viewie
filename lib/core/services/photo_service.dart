import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../models/photo_model.dart';
import '../../models/user_model.dart';
import '../constants/app_constants.dart';
import 'cloudinary_service.dart';

class PhotoService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final Uuid _uuid = const Uuid();

  /// Send a photo to friends
  /// Accepts XFile (from image_picker) or File
  Future<PhotoModel?> sendPhoto({
    required dynamic imageSource,
    required UserModel sender,
    required List<String> recipientIds,
  }) async {
    try {
      // Upload to Cloudinary (accepts XFile, File, or Uint8List)
      final uploadResult = await _cloudinaryService.uploadImage(imageSource);
      if (uploadResult == null) {
        throw Exception('Failed to upload image');
      }

      // Create photo document
      final photoId = _uuid.v4();
      final photo = PhotoModel(
        id: photoId,
        senderId: sender.uid,
        senderName: sender.displayName,
        senderPhotoUrl: sender.photoUrl,
        imageUrl: uploadResult['url']!,
        cloudinaryPublicId: uploadResult['publicId']!,
        recipientIds: recipientIds,
        createdAt: DateTime.now(),
      );

      // Save to Firestore
      await _firestore
          .collection(AppConstants.photosCollection)
          .doc(photoId)
          .set(photo.toFirestore());

      return photo;
    } catch (e) {
      print('Error sending photo: $e');
      return null;
    }
  }

  /// Get photos received by a user (stream)
  Stream<List<PhotoModel>> getReceivedPhotosStream(String userId) {
    return _firestore
        .collection(AppConstants.photosCollection)
        .where('recipientIds', arrayContains: userId)
        .orderBy('createdAt', descending: true)
        .limit(AppConstants.photoHistoryLimit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => PhotoModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Get photos sent by a user
  Stream<List<PhotoModel>> getSentPhotosStream(String userId) {
    return _firestore
        .collection(AppConstants.photosCollection)
        .where('senderId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(AppConstants.photoHistoryLimit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => PhotoModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Get all photos related to user (both sent and received)
  /// This combines sent and received photos into one stream
  Stream<List<PhotoModel>> getAllPhotosStream(String userId) {
    // We need to listen to both streams and combine them
    final receivedStream = getReceivedPhotosStream(userId);
    final sentStream = getSentPhotosStream(userId);

    // Combine both streams
    return receivedStream.asyncMap((receivedPhotos) async {
      // Get sent photos
      final sentSnapshot = await _firestore
          .collection(AppConstants.photosCollection)
          .where('senderId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(AppConstants.photoHistoryLimit)
          .get();

      final sentPhotos = sentSnapshot.docs
          .map((doc) => PhotoModel.fromFirestore(doc))
          .toList();

      // Combine and remove duplicates (in case user sent to themselves)
      final allPhotos = <String, PhotoModel>{};
      for (final photo in receivedPhotos) {
        allPhotos[photo.id] = photo;
      }
      for (final photo in sentPhotos) {
        allPhotos[photo.id] = photo;
      }

      // Sort by createdAt descending
      final photoList = allPhotos.values.toList();
      photoList.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return photoList;
    });
  }

  /// Get latest photo for widget display
  Future<PhotoModel?> getLatestPhoto(String userId) async {
    final snapshot = await _firestore
        .collection(AppConstants.photosCollection)
        .where('recipientIds', arrayContains: userId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      return PhotoModel.fromFirestore(snapshot.docs.first);
    }
    return null;
  }

  /// Add reaction to a photo
  Future<void> addReaction({
    required String photoId,
    required String userId,
    required String emoji,
  }) async {
    await _firestore
        .collection(AppConstants.photosCollection)
        .doc(photoId)
        .update({'reactions.$userId': emoji});
  }

  /// Remove reaction from a photo
  Future<void> removeReaction({
    required String photoId,
    required String userId,
  }) async {
    await _firestore
        .collection(AppConstants.photosCollection)
        .doc(photoId)
        .update({'reactions.$userId': FieldValue.delete()});
  }

  /// Get a single photo by ID
  Future<PhotoModel?> getPhotoById(String photoId) async {
    final doc = await _firestore
        .collection(AppConstants.photosCollection)
        .doc(photoId)
        .get();

    if (doc.exists) {
      return PhotoModel.fromFirestore(doc);
    }
    return null;
  }
}
