import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';

class BookingModel {
  const BookingModel({
    required this.id,
    required this.bookingCode,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.destinationId,
    required this.destinationName,
    required this.visitDate,
    required this.visitorCount,
    required this.ticketPrice,
    required this.totalPrice,
    required this.status,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.mitraId,
  });

  final String id;
  final String bookingCode;
  final String userId;
  final String userName;
  final String userEmail;
  final String destinationId;
  final String destinationName;
  final String? mitraId;
  final DateTime visitDate;
  final int visitorCount;
  final double ticketPrice;
  final double totalPrice;
  final BookingStatus status;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory BookingModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return BookingModel(
      id: (data['id'] as String?) ?? doc.id,
      bookingCode: (data['bookingCode'] as String?) ?? 'TM-000000',
      userId: (data['userId'] as String?) ?? '',
      userName: (data['userName'] as String?) ?? 'Wisatawan',
      userEmail: (data['userEmail'] as String?) ?? '',
      destinationId: (data['destinationId'] as String?) ?? '',
      destinationName: (data['destinationName'] as String?) ?? '',
      mitraId: data['mitraId'] as String?,
      visitDate: _parseTimestamp(data['visitDate']),
      visitorCount: ((data['visitorCount'] as num?) ?? 1).toInt(),
      ticketPrice: ((data['ticketPrice'] as num?) ?? 0).toDouble(),
      totalPrice: ((data['totalPrice'] as num?) ?? 0).toDouble(),
      status: BookingStatus.fromValue(data['status'] as String?),
      notes: (data['notes'] as String?) ?? '',
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bookingCode': bookingCode,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'destinationId': destinationId,
      'destinationName': destinationName,
      'mitraId': mitraId,
      'visitDate': Timestamp.fromDate(visitDate),
      'visitorCount': visitorCount,
      'ticketPrice': ticketPrice,
      'totalPrice': totalPrice,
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
