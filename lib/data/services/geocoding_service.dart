import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../models/api_models.dart';

/// Integrasi Public API nyata OpenStreetMap Nominatim (https://nominatim.org/).
///
/// Mematuhi kebijakan penggunaan Nominatim:
/// - Menyertakan header User-Agent yang jelas.
/// - Menerapkan throttle minimal 1.1 detik antar request.
/// - Menyimpan cache hasil pencarian di memori.
class GeocodingService {
  GeocodingService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, List<GeocodingResultModel>> _cache = {};
  final Map<String, String> _reverseCache = {};
  DateTime? _lastRequestAt;

  Future<void> _respectRateLimit() async {
    if (_lastRequestAt != null) {
      final elapsed = DateTime.now().difference(_lastRequestAt!);
      if (elapsed < const Duration(milliseconds: 1100)) {
        await Future<void>.delayed(
          const Duration(milliseconds: 1100) - elapsed,
        );
      }
    }
    _lastRequestAt = DateTime.now();
  }

  Future<List<GeocodingResultModel>> searchLocation(String query) async {
    final normalized = query.trim().toLowerCase();
    if (normalized.length < 3) return const [];

    final cached = _cache[normalized];
    if (cached != null) return cached;

    // Rate limit 1 request per ~1.1 detik sesuai Nominatim Usage Policy.
    await _respectRateLimit();

    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': query.trim(),
      'format': 'jsonv2',
      'limit': '5',
      'accept-language': 'id',
    });

    try {
      final response = await _client.get(
        uri,
        headers: const {
          'User-Agent': AppConstants.nominatimUserAgent,
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 429) {
        throw const AppException(
          'Terlalu banyak permintaan pencarian lokasi. Tunggu sebentar lalu coba lagi.',
        );
      }
      if (response.statusCode != 200) {
        throw AppException(
          'Gagal mencari lokasi (HTTP ${response.statusCode}).',
        );
      }

      final rawList = jsonDecode(response.body) as List<dynamic>;
      final results = rawList.map((item) {
        final map = item as Map<String, dynamic>;
        return GeocodingResultModel(
          displayName: (map['display_name'] as String?) ?? '',
          latitude: double.tryParse('${map['lat']}') ?? 0,
          longitude: double.tryParse('${map['lon']}') ?? 0,
        );
      }).toList();

      _cache[normalized] = results;
      return results;
    } on SocketException {
      throw const AppException(
        'Tidak ada koneksi internet. Pencarian lokasi gagal.',
      );
    } on TimeoutException {
      throw const AppException(
        'Layanan pencarian lokasi tidak merespons tepat waktu. Coba lagi.',
      );
    }
  }

  /// Reverse geocoding: mengubah titik koordinat (latitude, longitude) menjadi
  /// alamat lengkap otomatis.
  Future<String> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    final key =
        '${latitude.toStringAsFixed(4)},${longitude.toStringAsFixed(4)}';
    final cached = _reverseCache[key];
    if (cached != null) return cached;

    await _respectRateLimit();

    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'lat': latitude.toString(),
      'lon': longitude.toString(),
      'format': 'jsonv2',
      'accept-language': 'id',
    });

    try {
      final response = await _client.get(
        uri,
        headers: const {
          'User-Agent': AppConstants.nominatimUserAgent,
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 429) {
        throw const AppException(
          'Terlalu banyak permintaan alamat. Tunggu sebentar lalu ketuk lagi.',
        );
      }
      if (response.statusCode != 200) {
        throw AppException(
          'Gagal mengambil alamat lokasi (HTTP ${response.statusCode}).',
        );
      }

      final map = jsonDecode(response.body) as Map<String, dynamic>;
      final displayName = ((map['display_name'] as String?) ?? '').trim();
      final result = displayName.isNotEmpty
          ? displayName
          : '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
      _reverseCache[key] = result;
      return result;
    } on SocketException {
      throw const AppException(
        'Tidak ada koneksi internet. Gagal mengambil alamat otomatis.',
      );
    } on TimeoutException {
      throw const AppException(
        'Permintaan alamat terlalu lama. Silakan ketuk ulang titik peta.',
      );
    }
  }
}
