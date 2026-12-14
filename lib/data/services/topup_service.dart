import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/constants/payment_methods.dart';
import '../../core/errors/app_exception.dart';
import '../models/topup_request_model.dart';

class TopUpService {
  static const double minTopUpAmount = 10000;
  static const int maxProofBytes = 550 * 1024;

  FirebaseFirestore get _db {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _requests =>
      _db.collection(FirestorePaths.topUpRequests);

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(FirestorePaths.users);

  Stream<List<TopUpRequestModel>> watchUserRequests(String userId) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<TopUpRequestModel>>.value(const []);
    }
    return _requests
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(TopUpRequestModel.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<TopUpRequestModel>> watchAllRequestsForAdmin() {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<TopUpRequestModel>>.value(const []);
    }
    return _requests.snapshots().map((snap) {
      final list = snap.docs.map(TopUpRequestModel.fromDoc).toList();
      list.sort((a, b) {
        if (a.status == TopUpStatus.pending && b.status != TopUpStatus.pending) {
          return -1;
        }
        if (a.status != TopUpStatus.pending && b.status == TopUpStatus.pending) {
          return 1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
      return list;
    });
  }

  Future<void> submitTopUpRequest({
    required String userId,
    required String userName,
    required String userEmail,
    required double amount,
    required TopUpPaymentMethod paymentMethod,
    required Uint8List proofBytes,
    required String senderNote,
  }) async {
    if (amount < minTopUpAmount) {
      throw const AppException('Minimal nominal top-up adalah Rp 10.000.');
    }
    if (proofBytes.isEmpty) {
      throw const AppException('Foto bukti transfer wajib dilampirkan.');
    }
    if (proofBytes.length > maxProofBytes) {
      throw const AppException(
        'Ukuran foto bukti terlalu besar (maks. ~550 KB). Pilih gambar yang lebih kecil atau foto ulang.',
      );
    }

    try {
      final doc = _requests.doc();
      final now = DateTime.now();
      final model = TopUpRequestModel(
        id: doc.id,
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        amount: amount,
        paymentMethod: paymentMethod,
        destinationAccount:
            '${paymentMethod.label} - ${paymentMethod.accountNumber} (${paymentMethod.accountHolder})',
        proofImageBase64: base64Encode(proofBytes),
        status: TopUpStatus.pending,
        senderNote: senderNote.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await doc.set(model.toMap());
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  /// Menyetujui top-up dan menambahkan saldo user secara atomik via Transaction.
  Future<void> approveTopUpRequest({
    required String requestId,
    required String adminUid,
    String? adminNote,
  }) async {
    try {
      final now = DateTime.now();
      await _db.runTransaction((tx) async {
        final reqRef = _requests.doc(requestId);
        final reqSnap = await tx.get(reqRef);
        if (!reqSnap.exists) {
          throw const AppException('Pengajuan top-up tidak ditemukan.');
        }

        final reqData = reqSnap.data()!;
        if (reqData['status'] != TopUpStatus.pending.value) {
          throw const AppException(
            'Pengajuan top-up ini sudah pernah diproses sebelumnya.',
          );
        }

        final targetUid = reqData['userId'] as String;
        final amount = ((reqData['amount'] as num?) ?? 0).toDouble();
        final userRef = _users.doc(targetUid);
        final userSnap = await tx.get(userRef);
        if (!userSnap.exists) {
          throw const AppException('Akun pengguna tujuan tidak ditemukan.');
        }

        final currentBalance =
            ((userSnap.data()?['balance'] as num?) ?? 0).toDouble();

        tx.update(userRef, {
          'balance': currentBalance + amount,
          'updatedAt': Timestamp.fromDate(now),
        });

        tx.update(reqRef, {
          'status': TopUpStatus.approved.value,
          'reviewedBy': adminUid,
          'reviewedAt': Timestamp.fromDate(now),
          'adminNote': (adminNote ?? '').trim().isEmpty
              ? 'Bukti transfer valid & disetujui admin.'
              : adminNote!.trim(),
          'updatedAt': Timestamp.fromDate(now),
        });
      });
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  /// Menolak pengajuan top-up (saldo user tidak bertambah).
  Future<void> rejectTopUpRequest({
    required String requestId,
    required String adminUid,
    required String adminNote,
  }) async {
    try {
      final now = DateTime.now();
      await _db.runTransaction((tx) async {
        final reqRef = _requests.doc(requestId);
        final reqSnap = await tx.get(reqRef);
        if (!reqSnap.exists) {
          throw const AppException('Pengajuan top-up tidak ditemukan.');
        }
        final reqData = reqSnap.data()!;
        if (reqData['status'] != TopUpStatus.pending.value) {
          throw const AppException(
            'Pengajuan top-up ini sudah pernah diproses sebelumnya.',
          );
        }

        tx.update(reqRef, {
          'status': TopUpStatus.rejected.value,
          'reviewedBy': adminUid,
          'reviewedAt': Timestamp.fromDate(now),
          'adminNote': adminNote.trim().isEmpty
              ? 'Bukti transfer tidak valid / tidak sesuai.'
              : adminNote.trim(),
          'updatedAt': Timestamp.fromDate(now),
        });
      });
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }
}
