import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../constants/app_constants.dart';

class CloudinaryService {
  static String get _uploadUrl =>
      'https://api.cloudinary.com/v1_1/${AppConstants.cloudinaryCloudName}/image/upload';

  /// Upload an image to Cloudinary from XFile (cross-platform)
  /// Returns a map containing 'url' and 'publicId' on success
  Future<Map<String, String>?> uploadImage(dynamic imageSource) async {
    try {
      if (imageSource is XFile) {
        return await uploadXFile(imageSource);
      } else if (imageSource is File) {
        return await uploadFile(imageSource);
      } else if (imageSource is Uint8List) {
        return await uploadBytes(imageSource);
      }
      throw Exception('Unsupported image source type');
    } catch (e) {
      print('Error uploading to Cloudinary: $e');
      return null;
    }
  }

  /// Upload from XFile (works on all platforms including web)
  Future<Map<String, String>?> uploadXFile(XFile xFile) async {
    try {
      final bytes = await xFile.readAsBytes();
      return await uploadBytes(bytes, filename: xFile.name);
    } catch (e) {
      print('Error uploading XFile to Cloudinary: $e');
      return null;
    }
  }

  /// Upload from File (mobile only)
  Future<Map<String, String>?> uploadFile(File imageFile) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(_uploadUrl));

      // Add the file
      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );

      // Add upload preset (unsigned upload)
      request.fields['upload_preset'] = AppConstants.cloudinaryUploadPreset;

      // Add folder for organization
      request.fields['folder'] = 'viewie_photos';

      // Send the request
      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(responseData);
        return {
          'url': jsonResponse['secure_url'] as String,
          'publicId': jsonResponse['public_id'] as String,
        };
      } else {
        print('Cloudinary upload failed: ${response.statusCode}');
        print('Response: $responseData');
        return null;
      }
    } catch (e) {
      print('Error uploading file to Cloudinary: $e');
      return null;
    }
  }

  /// Upload from bytes (works on web)
  Future<Map<String, String>?> uploadBytes(
    Uint8List bytes, {
    String? filename,
  }) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(_uploadUrl));

      // Add the file from bytes
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename:
              filename ?? 'image_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      );

      // Add upload preset (unsigned upload)
      request.fields['upload_preset'] = AppConstants.cloudinaryUploadPreset;

      // Add folder for organization
      request.fields['folder'] = 'viewie_photos';

      // Send the request
      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(responseData);
        return {
          'url': jsonResponse['secure_url'] as String,
          'publicId': jsonResponse['public_id'] as String,
        };
      } else {
        print('Cloudinary upload failed: ${response.statusCode}');
        print('Response: $responseData');
        return null;
      }
    } catch (e) {
      print('Error uploading bytes to Cloudinary: $e');
      return null;
    }
  }

  /// Get optimized image URL with transformations
  String getOptimizedUrl(
    String publicId, {
    int? width,
    int? height,
    int quality = 80,
  }) {
    final transforms = <String>[];

    if (width != null) transforms.add('w_$width');
    if (height != null) transforms.add('h_$height');
    transforms.add('q_$quality');
    transforms.add('f_auto'); // Auto format
    transforms.add('c_fill'); // Fill mode

    final transformString = transforms.join(',');

    return 'https://res.cloudinary.com/${AppConstants.cloudinaryCloudName}/image/upload/$transformString/$publicId';
  }

  /// Get thumbnail URL for widget display
  String getThumbnailUrl(String publicId) {
    return getOptimizedUrl(publicId, width: 300, height: 300, quality: 70);
  }

  /// Delete an image from Cloudinary (requires signed request - implement on backend)
  Future<bool> deleteImage(String publicId) async {
    // Note: Deletion requires authentication
    // For production, this should be handled by a backend service
    // or use signed uploads with the API secret
    print('Delete image functionality requires backend implementation');
    return false;
  }
}
