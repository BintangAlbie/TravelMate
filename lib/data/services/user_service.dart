import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/errors/app_exception.dart';
import '../models/user_model.dart';

class UserService {
  FirebaseFirestore get _db {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException(
        'Firebase belum terhubung. Jalankan `flutterfire configure` terlebih dahulu.',
      );
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(FirestorePaths.users);

  /// Membuat dokumen profil akun baru: `user` (wisatawan) atau `mitra` (pengelola destinasi).
  /// Role `admin` DILARANG dibuat lewat jalur registrasi publik.
  Future<UserModel> createUserProfile({
    required String uid,
    required String name,
    required String email,
    required String phone,
    bool registerAsMitra = false,
    String? mitraBusinessName,
    Uint8List? mitraProofBytes,
  }) async {
    if (registerAsMitra) {
      if ((mitraBusinessName ?? '').trim().isEmpty) {
        throw const AppException('Nama tempat wisata / usaha wajib diisi.');
      }
      if (mitraProofBytes == null || mitraProofBytes.isEmpty) {
        throw const AppException(
          'Foto bukti kepemilikan / foto real lokasi wisata wajib dilampirkan.',
        );
      }
      if (mitraProofBytes.length > 550 * 1024) {
        throw const AppException(
          'Ukuran foto bukti terlalu besar (maks. ~550 KB). Pilih gambar lebih kecil.',
        );
      }
    }

    try {
      final now = DateTime.now();
      final user = UserModel(
        uid: uid,
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: registerAsMitra ? UserRole.mitra : UserRole.user,
        balance: 0,
        mitraStatus:
            registerAsMitra ? MitraVerificationStatus.pending.value : null,
        mitraBusinessName:
            registerAsMitra ? mitraBusinessName!.trim() : null,
        mitraProofBase64:
            registerAsMitra ? base64Encode(mitraProofBytes!) : null,
        createdAt: now,
        updatedAt: now,
      );
      await _users.doc(uid).set(user.toMap());
      return user;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  /// Mitra yang ditolak dapat mengirim ulang foto bukti kepemilikan agar dicek ulang Admin.
  Future<void> resubmitMitraProof({
    required String uid,
    required String businessName,
    required Uint8List proofBytes,
  }) async {
    if (proofBytes.length > 550 * 1024) {
      throw const AppException('Ukuran foto bukti terlalu besar (maks. ~550 KB).');
    }
    try {
      await _users.doc(uid).update({
        'mitraBusinessName': businessName.trim(),
        'mitraProofBase64': base64Encode(proofBytes),
        'mitraStatus': MitraVerificationStatus.pending.value,
        'mitraAdminNote': null,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  /// Hanya Admin: menyetujui atau menolak akun Mitra setelah memeriksa bukti foto kepemilikan.
  Future<void> verifyMitraAccount({
    required String mitraUid,
    required bool approved,
    String? adminNote,
  }) async {
    try {
      await _users.doc(mitraUid).update({
        'mitraStatus': approved
            ? MitraVerificationStatus.approved.value
            : MitraVerificationStatus.rejected.value,
        'mitraAdminNote': (adminNote ?? '').trim().isEmpty
            ? (approved
                ? 'Bukti kepemilikan valid. Akun Pengelola Destinasi diaktifkan.'
                : 'Bukti kepemilikan kurang jelas / tidak sesuai.')
            : adminNote!.trim(),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<UserModel?> getUserByUid(String uid) async {
    try {
      final doc = await _users.doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromDoc(doc);
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Stream<UserModel?> watchUser(String uid) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<UserModel?>.value(null);
    }
    return _users.doc(uid).snapshots().map(
          (doc) => doc.exists ? UserModel.fromDoc(doc) : null,
        );
  }

  Stream<List<UserModel>> watchAllUsers() {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<UserModel>>.value(const []);
    }
    return _users
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(UserModel.fromDoc).toList());
  }

  /// Hanya mengubah field profil yang aman (tidak menyentuh `role` atau `uid`).
  Future<void> updateProfile({
    required String uid,
    required String name,
    required String phone,
    String? photoUrl,
  }) async {
    try {
      final payload = <String, dynamic>{
        'name': name.trim(),
        'phone': phone.trim(),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };
      if (photoUrl != null) {
        payload['photoUrl'] = photoUrl;
      }
      await _users.doc(uid).update(payload);
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<String> uploadAvatar({
    required String uid,
    required File file,
  }) async {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    try {
      final fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref(
        StoragePaths.userAvatar(uid, fileName),
      );
      await ref.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      return await ref.getDownloadURL();
    } catch (_) {
      // Fallback aman untuk Firebase Spark Plan (tanpa Firebase Storage):
      // simpan avatar terkompresi langsung sebagai data URI Base64 di Firestore.
      final bytes = await file.readAsBytes();
      if (bytes.length > 350 * 1024) {
        throw const AppException(
          'Ukuran foto profil terlalu besar. Pilih gambar yang lebih kecil.',
        );
      }
      return 'data:image/jpeg;base64,${base64Encode(bytes)}';
    }
  }

  Stream<Set<String>> watchFavoriteIds(String uid) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<Set<String>>.value(const {});
    }
    return _users
        .doc(uid)
        .collection(FirestorePaths.favoritesSubcollection)
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toSet());
  }

  Future<void> toggleFavorite({
    required String uid,
    required String destinationId,
    required bool currentlyFavorite,
  }) async {
    try {
      final docRef = _users
          .doc(uid)
          .collection(FirestorePaths.favoritesSubcollection)
          .doc(destinationId);
      if (currentlyFavorite) {
        await docRef.delete();
      } else {
        await docRef.set({
          'destinationId': destinationId,
          'createdAt': Timestamp.fromDate(DateTime.now()),
        });
      }
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }
}
