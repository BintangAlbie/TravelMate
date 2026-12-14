import 'package:firebase_auth/firebase_auth.dart';

/// Exception terstruktur untuk seluruh layer TravelMate.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;

  /// Mengubah [FirebaseAuthException] menjadi pesan bahasa Indonesia yang jelas.
  factory AppException.fromFirebaseAuth(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return AppException('Format email tidak valid.', code: error.code);
      case 'user-disabled':
        return AppException('Akun ini dinonaktifkan oleh admin.', code: error.code);
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AppException('Email atau password tidak sesuai.', code: error.code);
      case 'email-already-in-use':
        return AppException('Email sudah terdaftar. Silakan login.', code: error.code);
      case 'weak-password':
        return AppException('Password terlalu lemah (minimal 6 karakter).', code: error.code);
      case 'too-many-requests':
        return AppException(
          'Terlalu banyak percobaan. Tunggu beberapa saat lalu coba lagi.',
          code: error.code,
        );
      case 'network-request-failed':
        return AppException(
          'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.',
          code: error.code,
        );
      default:
        return AppException(
          error.message ?? 'Terjadi kesalahan autentikasi.',
          code: error.code,
        );
    }
  }

  /// Mengubah [FirebaseException] (Firestore / Storage) menjadi pesan ramah pengguna.
  factory AppException.fromFirebase(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return AppException(
          'Akses ditolak oleh aturan keamanan Firebase.',
          code: error.code,
        );
      case 'unavailable':
        return AppException(
          'Layanan Firebase sedang tidak terjangkau. Periksa koneksi internet.',
          code: error.code,
        );
      case 'not-found':
        return AppException('Data yang diminta tidak ditemukan.', code: error.code);
      case 'unauthenticated':
        return AppException('Sesi login tidak valid. Silakan login kembali.', code: error.code);
      default:
        return AppException(
          error.message ?? 'Terjadi kesalahan saat mengakses Firebase.',
          code: error.code,
        );
    }
  }
}
