import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';

class TripModel {
  const TripModel({
    required this.id,
    required this.userId,
    required this.tripName,
    required this.startDate,
    required this.endDate,
    required this.participantCount,
    required this.budget,
    required this.status,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String tripName;
  final DateTime startDate;
  final DateTime endDate;
  final int participantCount;
  final double budget;
  final TripStatus status;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory TripModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return TripModel(
      id: (data['id'] as String?) ?? doc.id,
      userId: (data['userId'] as String?) ?? '',
      tripName: (data['tripName'] as String?) ?? '',
      startDate: _parseTimestamp(data['startDate']),
      endDate: _parseTimestamp(data['endDate']),
      participantCount: ((data['participantCount'] as num?) ?? 1).toInt(),
      budget: ((data['budget'] as num?) ?? 0).toDouble(),
      status: TripStatus.fromValue(data['status'] as String?),
      notes: (data['notes'] as String?) ?? '',
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'tripName': tripName,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'participantCount': participantCount,
      'budget': budget,
      'status': status.value,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }
}
