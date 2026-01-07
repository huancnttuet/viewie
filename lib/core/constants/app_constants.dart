import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  // App Info
  static const String appName = 'Viewie';
  static const String appVersion = '1.0.0';

  // Firebase Collections
  static const String usersCollection = 'users';
  static const String photosCollection = 'photos';
  static const String friendRequestsCollection = 'friendRequests';

  // Cloudinary Config - loaded from .env
  static String get cloudinaryCloudName =>
      dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
  static String get cloudinaryApiKey => dotenv.env['CLOUDINARY_API_KEY'] ?? '';
  static String get cloudinaryApiSecret =>
      dotenv.env['CLOUDINARY_API_SECRET'] ?? '';
  static String get cloudinaryUploadPreset =>
      dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? 'viewie_photos';

  // Limits
  static const int maxFriendsCount = 20;
  static const int photoHistoryLimit = 100;

  // Reactions
  static const List<String> availableReactions = [
    '❤️',
    '😂',
    '😮',
    '😢',
    '🔥',
    '👏',
  ];
}
