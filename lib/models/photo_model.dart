import 'package:cloud_firestore/cloud_firestore.dart';

class PhotoModel {
  final String id;
  final String senderId;
  final String senderName;
  final String? senderPhotoUrl;
  final String imageUrl;
  final String cloudinaryPublicId;
  final List<String> recipientIds;
  final DateTime createdAt;
  final Map<String, String> reactions; // userId -> emoji

  PhotoModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.senderPhotoUrl,
    required this.imageUrl,
    required this.cloudinaryPublicId,
    required this.recipientIds,
    required this.createdAt,
    this.reactions = const {},
  });

  factory PhotoModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PhotoModel(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      senderPhotoUrl: data['senderPhotoUrl'],
      imageUrl: data['imageUrl'] ?? '',
      cloudinaryPublicId: data['cloudinaryPublicId'] ?? '',
      recipientIds: List<String>.from(data['recipientIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reactions: Map<String, String>.from(data['reactions'] ?? {}),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      'senderPhotoUrl': senderPhotoUrl,
      'imageUrl': imageUrl,
      'cloudinaryPublicId': cloudinaryPublicId,
      'recipientIds': recipientIds,
      'createdAt': Timestamp.fromDate(createdAt),
      'reactions': reactions,
    };
  }

  PhotoModel copyWith({
    String? id,
    String? senderId,
    String? senderName,
    String? senderPhotoUrl,
    String? imageUrl,
    String? cloudinaryPublicId,
    List<String>? recipientIds,
    DateTime? createdAt,
    Map<String, String>? reactions,
  }) {
    return PhotoModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderPhotoUrl: senderPhotoUrl ?? this.senderPhotoUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      cloudinaryPublicId: cloudinaryPublicId ?? this.cloudinaryPublicId,
      recipientIds: recipientIds ?? this.recipientIds,
      createdAt: createdAt ?? this.createdAt,
      reactions: reactions ?? this.reactions,
    );
  }
}
