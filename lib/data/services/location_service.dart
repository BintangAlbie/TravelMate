import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Jenis kendala saat membaca lokasi GPS perangkat.
enum LocationIssue {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
}

/// Hasil pembacaan lokasi perangkat dari [LocationService].
class LocationResult {
  const LocationResult._({
    this.position,
    this.isCachedFallback = false,
    this.issue,
    this.message,
  });

  factory LocationResult.success(
    Position position, {
    bool isCachedFallback = false,
  }) {
    return LocationResult._(
      position: position,
      isCachedFallback: isCachedFallback,
    );
  }

  factory LocationResult.failure(LocationIssue issue, String message) {
    return LocationResult._(
      issue: issue,
      message: message,
    );
  }

  final Position? position;
  final bool isCachedFallback;
  final LocationIssue? issue;
  final String? message;

  bool get isSuccess => position != null;
}

/// Layanan pembacaan GPS perangkat yang tangguh untuk Android & iOS
/// (cek layanan GPS, izin lokasi, serta fallback Fused → Balanced → LocationManager → LastKnown).
class LocationService {
  LocationService._();

  static Future<LocationResult>? _inFlightRequest;

  static Future<LocationResult> getCurrentLocation() {
    final existing = _inFlightRequest;
    if (existing != null) return existing;

    final future = _acquireLocation().whenComplete(() {
      _inFlightRequest = null;
    });
    _inFlightRequest = future;
    return future;
  }

  static Future<LocationResult> _acquireLocation() async {
    // 1. Pastikan izin lokasi diberikan terlebih dahulu
    LocationPermission permission;
    try {
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
    } catch (_) {
      return LocationResult.failure(
        LocationIssue.unavailable,
        'Gagal memeriksa izin lokasi perangkat. Coba ulangi beberapa saat lagi.',
      );
    }

    if (permission == LocationPermission.denied) {
      return LocationResult.failure(
        LocationIssue.permissionDenied,
        'Izin lokasi ditolak. Izinkan akses lokasi agar posisi GPS bisa terbaca.',
      );
    }

    if (permission == LocationPermission.deniedForever) {
      return LocationResult.failure(
        LocationIssue.permissionDeniedForever,
        'Izin lokasi diblokir permanen. Aktifkan izin Lokasi untuk TravelMate di Pengaturan Aplikasi.',
      );
    }

    // 2. Pastikan toggle Lokasi / GPS di HP sedang aktif
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationResult.failure(
          LocationIssue.serviceDisabled,
          'Layanan Lokasi (GPS) perangkat sedang mati. Nyalakan GPS terlebih dahulu lalu coba lagi.',
        );
      }
    } catch (_) {
      // Beberapa perangkat Android mengembalikan error sementara saat mengecek
      // status Google Play Services; lanjutkan ke percobaan pembacaan langsung.
    }

    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

    // Cek apakah pengguna hanya mengizinkan lokasi perkiraan (Android 12+)
    var preferBalanced = false;
    try {
      final accuracyStatus = await Geolocator.getLocationAccuracy();
      if (accuracyStatus == LocationAccuracyStatus.reduced) {
        preferBalanced = true;
      }
    } catch (_) {}

    // 3. Tier 1: Pembacaan langsung (FusedLocationProvider / CLLocationManager)
    final primaryPos = await _tryGetPosition(
      isAndroid
          ? AndroidSettings(
              accuracy: preferBalanced
                  ? LocationAccuracy.medium
                  : LocationAccuracy.high,
              timeLimit: const Duration(seconds: 7),
            )
          : LocationSettings(
              accuracy: preferBalanced
                  ? LocationAccuracy.medium
                  : LocationAccuracy.high,
              timeLimit: const Duration(seconds: 7),
            ),
    );
    if (primaryPos != null) {
      return LocationResult.success(primaryPos);
    }

    // 4. Tier 2 (Android): Mode Balanced (Wi-Fi + Seluler + GPS — andal di dalam ruangan)
    if (isAndroid && !preferBalanced) {
      final balancedPos = await _tryGetPosition(
        AndroidSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 6),
        ),
      );
      if (balancedPos != null) {
        return LocationResult.success(balancedPos);
      }
    }

    // 5. Tier 3 (Android): Fallback ke Android LocationManager langsung
    //    (melewati kendala checkLocationSettings Google Play Services pada sebagian HP)
    if (isAndroid) {
      final legacyPos = await _tryGetPosition(
        AndroidSettings(
          accuracy: LocationAccuracy.medium,
          forceLocationManager: true,
          timeLimit: const Duration(seconds: 7),
        ),
      );
      if (legacyPos != null) {
        return LocationResult.success(legacyPos);
      }
    }

    // 6. Tier 4: Gunakan posisi terakhir yang tersimpan di perangkat jika masih tersedia
    final lastKnown = await _tryLastKnownPosition(isAndroid: isAndroid);
    if (lastKnown != null) {
      return LocationResult.success(lastKnown, isCachedFallback: true);
    }

    // Periksa ulang apakah layanan GPS dimatikan selama proses
    try {
      final stillEnabled = await Geolocator.isLocationServiceEnabled();
      if (!stillEnabled) {
        return LocationResult.failure(
          LocationIssue.serviceDisabled,
          'Layanan Lokasi (GPS) perangkat sedang mati. Nyalakan GPS lalu coba lagi.',
        );
      }
    } catch (_) {}

    return LocationResult.failure(
      LocationIssue.unavailable,
      'Sinyal GPS belum tertangkap. Pastikan GPS & internet aktif, coba di dekat jendela, atau cari kota secara manual.',
    );
  }

  static Future<Position?> _tryGetPosition(LocationSettings settings) async {
    try {
      return await Geolocator.getCurrentPosition(locationSettings: settings);
    } on LocationServiceDisabledException {
      return null;
    } on TimeoutException {
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<Position?> _tryLastKnownPosition({
    required bool isAndroid,
  }) async {
    try {
      final pos = await Geolocator.getLastKnownPosition();
      if (pos != null) return pos;
    } catch (_) {}

    if (isAndroid) {
      try {
        final pos = await Geolocator.getLastKnownPosition(
          forceAndroidLocationManager: true,
        );
        if (pos != null) return pos;
      } catch (_) {}
    }

    return null;
  }

  /// Menampilkan dialog/toast yang informatif dan menyediakan pintasan ke pengaturan HP.
  static Future<void> showFailureFeedback(
    BuildContext context,
    LocationResult result,
  ) async {
    if (!context.mounted) return;
    final msg = result.message ?? 'Tidak dapat membaca lokasi GPS saat ini.';

    if (result.issue == LocationIssue.serviceDisabled) {
      await GlassDialog.show(
        context: context,
        title: 'GPS Belum Aktif',
        message: msg,
        actions: [
          GlassDialogAction(
            label: 'Nanti',
            onPressed: () => Navigator.of(context).pop(),
          ),
          GlassDialogAction(
            label: 'Buka Pengaturan',
            isPrimary: true,
            onPressed: () async {
              Navigator.of(context).pop();
              await Geolocator.openLocationSettings();
            },
          ),
        ],
      );
      return;
    }

    if (result.issue == LocationIssue.permissionDeniedForever) {
      await GlassDialog.show(
        context: context,
        title: 'Izin Lokasi Diblokir',
        message: msg,
        actions: [
          GlassDialogAction(
            label: 'Batal',
            onPressed: () => Navigator.of(context).pop(),
          ),
          GlassDialogAction(
            label: 'Pengaturan Aplikasi',
            isPrimary: true,
            onPressed: () async {
              Navigator.of(context).pop();
              await Geolocator.openAppSettings();
            },
          ),
        ],
      );
      return;
    }

    GlassToast.show(
      context,
      message: msg,
      type: result.issue == LocationIssue.permissionDenied
          ? GlassToastType.warning
          : GlassToastType.error,
    );
  }
}
