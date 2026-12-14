import 'package:cloud_firestore/cloud_firestore.dart';

class TripDestinationModel {
  const TripDestinationModel({
    required this.id,
    required this.destinationId,
    required this.visitDate,
    required this.startTime,
    required this.endTime,
    required this.visitOrder,
    required this.durationMinutes,
    required this.notes,
    required this.createdAt,
  });

  final String id;
  final String destinationId;
  final DateTime visitDate;
  final String startTime;
  final String endTime;
  final int visitOrder;
  final int durationMinutes;
  final String notes;
  final DateTime createdAt;

  factory TripDestinationModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return TripDestinationModel(
      id: (data['id'] as String?) ?? doc.id,
      destinationId: (data['destinationId'] as String?) ?? '',
      visitDate: _parseTimestamp(data['visitDate']),
      startTime: (data['startTime'] as String?) ?? '09:00',
      endTime: (data['endTime'] as String?) ?? '11:00',
      visitOrder: ((data['visitOrder'] as num?) ?? 1).toInt(),
      durationMinutes: ((data['durationMinutes'] as num?) ?? 120).toInt(),
      notes: (data['notes'] as String?) ?? '',
      createdAt: _parseTimestamp(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'destinationId': destinationId,
      'visitDate': Timestamp.fromDate(visitDate),
      'startTime': startTime,
      'endTime': endTime,
      'visitOrder': visitOrder,
      'durationMinutes': durationMinutes,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }
}
