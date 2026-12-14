import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';

class DestinationModel {
  const DestinationModel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.ticketPrice,
    required this.openingHours,
    required this.imageUrls,
    required this.facilities,
    required this.rating,
    required this.reviewCount,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.ownerId,
    this.dailyQuota = 100,
  });

  final String id;
  final String categoryId;
  final String? ownerId;
  final String name;
  final String description;
  final String address;
  final double latitude;
  final double longitude;
  final double ticketPrice;
  final String openingHours;
  final int dailyQuota;
  final List<String> imageUrls;
  final List<String> facilities;
  final double rating;
  final int reviewCount;
  final DestinationStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  String? get coverImage => imageUrls.isNotEmpty ? imageUrls.first : null;

  factory DestinationModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return DestinationModel(
      id: (data['id'] as String?) ?? doc.id,
      categoryId: (data['categoryId'] as String?) ?? '',
      ownerId: data['ownerId'] as String?,
      name: (data['name'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      address: (data['address'] as String?) ?? '',
      latitude: ((data['latitude'] as num?) ?? 0).toDouble(),
      longitude: ((data['longitude'] as num?) ?? 0).toDouble(),
      ticketPrice: ((data['ticketPrice'] as num?) ?? 0).toDouble(),
      openingHours: (data['openingHours'] as String?) ?? '08:00 - 17:00',
      dailyQuota: ((data['dailyQuota'] as num?) ?? 100).toInt(),
      imageUrls: List<String>.from((data['imageUrls'] as List?) ?? const []),
      facilities: List<String>.from((data['facilities'] as List?) ?? const []),
      rating: ((data['rating'] as num?) ?? 0).toDouble(),
      reviewCount: ((data['reviewCount'] as num?) ?? 0).toInt(),
      status: DestinationStatus.fromValue(data['status'] as String?),
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'categoryId': categoryId,
      if (ownerId != null) 'ownerId': ownerId,
      'name': name,
      'description': description,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'ticketPrice': ticketPrice,
      'openingHours': openingHours,
      'dailyQuota': dailyQuota,
      'imageUrls': imageUrls,
      'facilities': facilities,
      'rating': rating,
      'reviewCount': reviewCount,
      'status': status.value,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }
}
