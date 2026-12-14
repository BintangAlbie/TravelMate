import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/payment_methods.dart';

class TopUpRequestModel {
  const TopUpRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.amount,
    required this.paymentMethod,
    required this.destinationAccount,
    required this.proofImageBase64,
    required this.status,
    required this.senderNote,
    required this.createdAt,
    required this.updatedAt,
    this.adminNote,
    this.reviewedBy,
    this.reviewedAt,
  });

  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final double amount;
  final TopUpPaymentMethod paymentMethod;
  final String destinationAccount;
  final String proofImageBase64;
  final TopUpStatus status;
  final String senderNote;
  final String? adminNote;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Uint8List? decodeProofBytes() {
    if (proofImageBase64.isEmpty) return null;
    try {
      return base64Decode(proofImageBase64);
    } catch (_) {
      return null;
    }
  }

  factory TopUpRequestModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return TopUpRequestModel(
      id: (data['id'] as String?) ?? doc.id,
      userId: (data['userId'] as String?) ?? '',
      userName: (data['userName'] as String?) ?? 'Wisatawan',
      userEmail: (data['userEmail'] as String?) ?? '',
      amount: ((data['amount'] as num?) ?? 0).toDouble(),
      paymentMethod:
          TopUpPaymentMethod.fromValue(data['paymentMethod'] as String?),
      destinationAccount: (data['destinationAccount'] as String?) ?? '',
      proofImageBase64: (data['proofImageBase64'] as String?) ?? '',
      status: TopUpStatus.fromValue(data['status'] as String?),
      senderNote: (data['senderNote'] as String?) ?? '',
      adminNote: data['adminNote'] as String?,
      reviewedBy: data['reviewedBy'] as String?,
      reviewedAt: data['reviewedAt'] is Timestamp
          ? (data['reviewedAt'] as Timestamp).toDate()
          : null,
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'amount': amount,
      'paymentMethod': paymentMethod.value,
      'destinationAccount': destinationAccount,
      'proofImageBase64': proofImageBase64,
      'status': status.value,
      'senderNote': senderNote,
      'adminNote': adminNote,
      'reviewedBy': reviewedBy,
      'reviewedAt':
          reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }
}
