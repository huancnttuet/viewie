import 'dart:async';
import 'package:flutter/material.dart';
import '../core/services/photo_service.dart';
import '../models/photo_model.dart';

class PhotoProvider extends ChangeNotifier {
  final PhotoService _photoService = PhotoService();

  List<PhotoModel> _allPhotos = []; // All photos (sent + received)
  List<PhotoModel> _receivedPhotos = [];
  List<PhotoModel> _sentPhotos = [];
  PhotoModel? _latestPhoto;
  bool _isLoading = false;
  String? _error;
  StreamSubscription<List<PhotoModel>>? _allPhotosSubscription;
  StreamSubscription<List<PhotoModel>>? _sentPhotosSubscription;

  List<PhotoModel> get allPhotos => _allPhotos;
  List<PhotoModel> get receivedPhotos =>
      _allPhotos; // Use allPhotos for home screen
  List<PhotoModel> get sentPhotos => _sentPhotos;
  PhotoModel? get latestPhoto => _latestPhoto;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void listenToPhotos(String userId) {
    print('PhotoProvider: listenToPhotos called for userId: $userId');

    _allPhotosSubscription?.cancel();
    _sentPhotosSubscription?.cancel();
    _error = null;

    // Listen to all photos (sent + received) for home screen
    _allPhotosSubscription = _photoService
        .getAllPhotosStream(userId)
        .listen(
          (photos) {
            print('PhotoProvider: Got ${photos.length} total photos');
            _allPhotos = photos;
            if (photos.isNotEmpty) {
              _latestPhoto = photos.first;
            }
            notifyListeners();
          },
          onError: (error) {
            print('PhotoProvider: Error getting photos: $error');
            _error = error.toString();
            notifyListeners();
          },
        );

    // Also listen to sent photos separately for the grid view
    _sentPhotosSubscription = _photoService
        .getSentPhotosStream(userId)
        .listen(
          (photos) {
            print('PhotoProvider: Sent ${photos.length} photos');
            _sentPhotos = photos;
            notifyListeners();
          },
          onError: (error) {
            print('PhotoProvider: Error getting sent photos: $error');
            _error = error.toString();
            notifyListeners();
          },
        );
  }

  Future<void> addReaction({
    required String photoId,
    required String userId,
    required String emoji,
  }) async {
    try {
      await _photoService.addReaction(
        photoId: photoId,
        userId: userId,
        emoji: emoji,
      );
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  void stopListening() {
    _allPhotosSubscription?.cancel();
    _sentPhotosSubscription?.cancel();
  }

  @override
  void dispose() {
    stopListening();
    super.dispose();
  }
}
