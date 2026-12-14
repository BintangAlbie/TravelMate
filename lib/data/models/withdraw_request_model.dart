import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';

class WithdrawRequestModel {
  const WithdrawRequestModel({
    required this.id,
    required this.mitraId,
    required this.mitraName,
    required this.mitraEmail,
    required this.amount,
    required this.bankName,
    required this.accountNumber,
    required this.accountHolder,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.adminNote,
    this.transferProofBase64,
    this.reviewedBy,
    this.reviewedAt,
  });

  final String id;
  final String mitraId;
  final String mitraName;
  final String mitraEmail;
  final double amount;
  final String bankName;
  final String accountNumber;
  final String accountHolder;
  final WithdrawStatus status;
  final String? adminNote;
  final String? transferProofBase64;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Uint8List? decodeTransferProofBytes() {
    if (transferProofBase64 == null || transferProofBase64!.isEmpty) {
      return null;
    }
    try {
      return base64Decode(transferProofBase64!);
    } catch (_) {
      return null;
    }
  }

  factory WithdrawRequestModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return WithdrawRequestModel(
      id: (data['id'] as String?) ?? doc.id,
      mitraId: (data['mitraId'] as String?) ?? '',
      mitraName: (data['mitraName'] as String?) ?? 'Mitra',
      mitraEmail: (data['mitraEmail'] as String?) ?? '',
      amount: ((data['amount'] as num?) ?? 0).toDouble(),
      bankName: (data['bankName'] as String?) ?? '',
      accountNumber: (data['accountNumber'] as String?) ?? '',
      accountHolder: (data['accountHolder'] as String?) ?? '',
      status: WithdrawStatus.fromValue(data['status'] as String?),
      adminNote: data['adminNote'] as String?,
      transferProofBase64: data['transferProofBase64'] as String?,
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
      'mitraId': mitraId,
      'mitraName': mitraName,
      'mitraEmail': mitraEmail,
      'amount': amount,
      'bankName': bankName,
      'accountNumber': accountNumber,
      'accountHolder': accountHolder,
      'status': status.value,
      'adminNote': adminNote,
      'transferProofBase64': transferProofBase64,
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
