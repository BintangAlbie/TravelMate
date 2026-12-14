import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/formatters.dart';
import '../models/withdraw_request_model.dart';

class WithdrawService {
  static const double minWithdrawAmount = 20000;
  static const int maxProofBytes = 550 * 1024;

  FirebaseFirestore get _db {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _withdraws =>
      _db.collection(FirestorePaths.withdrawRequests);

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(FirestorePaths.users);

  Stream<List<WithdrawRequestModel>> watchMitraWithdraws(String mitraId) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<WithdrawRequestModel>>.value(const []);
    }
    return _withdraws
        .where('mitraId', isEqualTo: mitraId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(WithdrawRequestModel.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<WithdrawRequestModel>> watchAllWithdrawsForAdmin() {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<WithdrawRequestModel>>.value(const []);
    }
    return _withdraws.snapshots().map((snap) {
      final list = snap.docs.map(WithdrawRequestModel.fromDoc).toList();
      list.sort((a, b) {
        if (a.status == WithdrawStatus.pending &&
            b.status != WithdrawStatus.pending) {
          return -1;
        }
        if (a.status != WithdrawStatus.pending &&
            b.status == WithdrawStatus.pending) {
          return 1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
      return list;
    });
  }

  /// Mitra mengajukan pencairan saldo: saldo langsung ditahan (dipotong) secara atomik.
  Future<void> submitWithdrawRequest({
    required String mitraId,
    required String mitraName,
    required String mitraEmail,
    required double amount,
    required String bankName,
    required String accountNumber,
    required String accountHolder,
  }) async {
    if (amount < minWithdrawAmount) {
      throw const AppException('Minimal pencairan saldo adalah Rp 20.000.');
    }
    if (accountNumber.trim().length < 5) {
      throw const AppException('Nomor rekening / e-wallet tidak valid.');
    }

    try {
      final doc = _withdraws.doc();
      final now = DateTime.now();
      final model = WithdrawRequestModel(
        id: doc.id,
        mitraId: mitraId,
        mitraName: mitraName.trim(),
        mitraEmail: mitraEmail.trim(),
        amount: amount,
        bankName: bankName.trim(),
        accountNumber: accountNumber.trim(),
        accountHolder: accountHolder.trim(),
        status: WithdrawStatus.pending,
        createdAt: now,
        updatedAt: now,
      );

      await _db.runTransaction((tx) async {
        final userRef = _users.doc(mitraId);
        final userSnap = await tx.get(userRef);
        final currentBalance =
            ((userSnap.data()?['balance'] as num?) ?? 0).toDouble();

        if (currentBalance < amount) {
          throw AppException(
            'Saldo Mitra tidak mencukupi (Saldo aktif: ${AppFormatters.currency(currentBalance)}).',
          );
        }

        tx.update(userRef, {
          'balance': currentBalance - amount,
          'updatedAt': Timestamp.fromDate(now),
        });
        tx.set(doc, model.toMap());
      });
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  /// Admin menyetujui pencairan saldo Mitra (opsional menyertakan foto bukti transfer).
  Future<void> approveWithdraw({
    required String withdrawId,
    required String adminUid,
    String? adminNote,
    Uint8List? transferProofBytes,
  }) async {
    if (transferProofBytes != null &&
        transferProofBytes.length > maxProofBytes) {
      throw const AppException(
        'Ukuran foto bukti transfer terlalu besar (maks. ~550 KB).',
      );
    }

    try {
      final now = DateTime.now();
      await _db.runTransaction((tx) async {
        final ref = _withdraws.doc(withdrawId);
        final snap = await tx.get(ref);
        if (!snap.exists) {
          throw const AppException('Pengajuan pencairan tidak ditemukan.');
        }
        if (snap.data()?['status'] != WithdrawStatus.pending.value) {
          throw const AppException('Pengajuan pencairan sudah diproses.');
        }

        tx.update(ref, {
          'status': WithdrawStatus.approved.value,
          'reviewedBy': adminUid,
          'reviewedAt': Timestamp.fromDate(now),
          'adminNote': (adminNote ?? '').trim().isEmpty
              ? 'Dana telah ditransfer ke rekening Mitra.'
              : adminNote!.trim(),
          if (transferProofBytes != null && transferProofBytes.isNotEmpty)
            'transferProofBase64': base64Encode(transferProofBytes),
          'updatedAt': Timestamp.fromDate(now),
        });
      });
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  /// Admin menolak pencairan → saldo otomatis dikembalikan ke `users/{mitraId}.balance`.
  Future<void> rejectWithdraw({
    required String withdrawId,
    required String adminUid,
    required String adminNote,
  }) async {
    try {
      final now = DateTime.now();
      await _db.runTransaction((tx) async {
        final ref = _withdraws.doc(withdrawId);
        final snap = await tx.get(ref);
        if (!snap.exists) {
          throw const AppException('Pengajuan pencairan tidak ditemukan.');
        }
        final data = snap.data()!;
        if (data['status'] != WithdrawStatus.pending.value) {
          throw const AppException('Pengajuan pencairan sudah diproses.');
        }

        final mitraId = data['mitraId'] as String;
        final amount = ((data['amount'] as num?) ?? 0).toDouble();
        final userRef = _users.doc(mitraId);
        final userSnap = await tx.get(userRef);

        if (userSnap.exists) {
          final currentBalance =
              ((userSnap.data()?['balance'] as num?) ?? 0).toDouble();
          tx.update(userRef, {
            'balance': currentBalance + amount,
            'updatedAt': Timestamp.fromDate(now),
          });
        }

        tx.update(ref, {
          'status': WithdrawStatus.rejected.value,
          'reviewedBy': adminUid,
          'reviewedAt': Timestamp.fromDate(now),
          'adminNote': adminNote.trim().isEmpty
              ? 'Pencairan ditolak, saldo dikembalikan ke akun Mitra.'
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
