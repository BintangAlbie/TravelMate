import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Hasil pemeriksaan status inisialisasi dan konektivitas Firebase.
class FirebaseConnectionReport {
  const FirebaseConnectionReport({
    required this.isInitialized,
    required this.isReachable,
    required this.summary,
    this.projectId,
    this.details,
  });

  final bool isInitialized;
  final bool isReachable;
  final String summary;
  final String? projectId;
  final String? details;
}

/// Pengelola inisialisasi resmi Firebase SDK untuk TravelMate.
///
/// Tidak menggunakan kredensial palsu: setelah menjalankan
/// `flutterfire configure`, teruskan `DefaultFirebaseOptions.currentPlatform`
/// ke [initialize] di `lib/main.dart`.
abstract final class FirebaseBootstrap {
  static bool _isInitialized = false;
  static String? _lastInitError;

  static bool get isInitialized => _isInitialized && Firebase.apps.isNotEmpty;
  static String? get lastInitError => _lastInitError;

  static String? get projectId =>
      isInitialized ? Firebase.app().options.projectId : null;

  /// Menginisialisasi [FirebaseApp] secara aman.
  ///
  /// Mengembalikan `true` jika konfigurasi Firebase asli tersedia dan berhasil
  /// diinisialisasi, atau `false` jika `flutterfire configure` belum dijalankan.
  static Future<bool> initialize({FirebaseOptions? options}) async {
    if (Firebase.apps.isNotEmpty) {
      _isInitialized = true;
      _lastInitError = null;
      return true;
    }

    try {
      await Firebase.initializeApp(options: options);
      _isInitialized = true;
      _lastInitError = null;
      return true;
    } on FirebaseException catch (e) {
      _isInitialized = false;
      _lastInitError = e.message ?? e.code;
      return false;
    } catch (e) {
      _isInitialized = false;
      _lastInitError = e.toString();
      return false;
    }
  }

  /// Menguji kesiapan Firebase Core, Auth, dan koneksi server Cloud Firestore.
  static Future<FirebaseConnectionReport> verifyConnection() async {
    if (!isInitialized) {
      return FirebaseConnectionReport(
        isInitialized: false,
        isReachable: false,
        summary: 'Layanan server belum terhubung.',
        details: _lastInitError ??
            'Periksa koneksi internet atau konfigurasi layanan aplikasi.',
      );
    }

    final currentProjectId = Firebase.app().options.projectId;
    final authUser = FirebaseAuth.instance.currentUser;

    try {
      // Uji ping ringan ke server Firestore (tanpa menulis data).
      // Jika belum login, Security Rules mengembalikan permission-denied, yang
      // tetap membuktikan koneksi ke server Firestore + Security Rules aktif.
      await FirebaseFirestore.instance
          .collection('categories')
          .limit(1)
          .get(const GetOptions(source: Source.server));

      return FirebaseConnectionReport(
        isInitialized: true,
        isReachable: true,
        projectId: currentProjectId,
        summary: 'Server terhubung dengan baik.',
        details: authUser == null
            ? 'Koneksi server aktif.'
            : 'Koneksi server aktif. Login sebagai ${authUser.email ?? authUser.uid}.',
      );
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        return FirebaseConnectionReport(
          isInitialized: true,
          isReachable: true,
          projectId: currentProjectId,
          summary: 'Server terhubung & proteksi keamanan aktif.',
          details: 'Server merespons sesuai aturan keamanan akses.',
        );
      }
      return FirebaseConnectionReport(
        isInitialized: true,
        isReachable: false,
        projectId: currentProjectId,
        summary: 'Server belum terjangkau saat ini.',
        details: '${e.code}: ${e.message ?? 'Periksa koneksi internet.'}',
      );
    } catch (e) {
      return FirebaseConnectionReport(
        isInitialized: true,
        isReachable: false,
        projectId: currentProjectId,
        summary: 'Gagal memverifikasi koneksi server.',
        details: e.toString(),
      );
    }
  }
}
