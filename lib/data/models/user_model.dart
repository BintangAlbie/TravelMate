import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';

class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.createdAt,
    required this.updatedAt,
    this.balance = 0,
    this.photoUrl,
    this.mitraStatus,
    this.mitraBusinessName,
    this.mitraProofBase64,
    this.mitraAdminNote,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String? photoUrl;
  final String role;
  final double balance;
  final String? mitraStatus;
  final String? mitraBusinessName;
  final String? mitraProofBase64;
  final String? mitraAdminNote;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isAdmin => role == UserRole.admin;
  bool get isMitra => role == UserRole.mitra;
  bool get isUser => role == UserRole.user;
  bool get hasValidRole => UserRole.isValid(role);

  MitraVerificationStatus get parsedMitraStatus =>
      MitraVerificationStatus.fromValue(mitraStatus);

  bool get isApprovedMitra =>
      isMitra && parsedMitraStatus == MitraVerificationStatus.approved;

  Uint8List? decodeMitraProofBytes() {
    if (mitraProofBase64 == null || mitraProofBase64!.isEmpty) return null;
    try {
      return base64Decode(mitraProofBase64!);
    } catch (_) {
      return null;
    }
  }

  factory UserModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return UserModel(
      uid: (data['uid'] as String?) ?? doc.id,
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      phone: (data['phone'] as String?) ?? '',
      photoUrl: data['photoUrl'] as String?,
      role: (data['role'] as String?) ?? '',
      balance: ((data['balance'] as num?) ?? 0).toDouble(),
      mitraStatus: data['mitraStatus'] as String?,
      mitraBusinessName: data['mitraBusinessName'] as String?,
      mitraProofBase64: data['mitraProofBase64'] as String?,
      mitraAdminNote: data['mitraAdminNote'] as String?,
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'photoUrl': photoUrl,
      'role': role,
      'balance': balance,
      if (mitraStatus != null) 'mitraStatus': mitraStatus,
      if (mitraBusinessName != null) 'mitraBusinessName': mitraBusinessName,
      if (mitraProofBase64 != null) 'mitraProofBase64': mitraProofBase64,
      if (mitraAdminNote != null) 'mitraAdminNote': mitraAdminNote,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  UserModel copyWith({
    String? name,
    String? phone,
    String? photoUrl,
    String? role,
    double? balance,
    String? mitraStatus,
    String? mitraBusinessName,
    String? mitraProofBase64,
    String? mitraAdminNote,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role ?? this.role,
      balance: balance ?? this.balance,
      mitraStatus: mitraStatus ?? this.mitraStatus,
      mitraBusinessName: mitraBusinessName ?? this.mitraBusinessName,
      mitraProofBase64: mitraProofBase64 ?? this.mitraProofBase64,
      mitraAdminNote: mitraAdminNote ?? this.mitraAdminNote,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }
}
