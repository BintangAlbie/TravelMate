import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../core/errors/app_exception.dart';
import '../models/api_models.dart';

/// Integrasi Public API nyata OSRM (https://project-osrm.org/) untuk rute jalan,
/// jarak jalan (km), durasi tempuh nyata (menit), dan geometri polyline.
class RouteService {
  RouteService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, RouteResultModel> _cache = {};

  Future<RouteResultModel> fetchDrivingRoute(List<LatLng> waypoints) async {
    if (waypoints.length < 2) {
      throw const AppException(
        'Minimal diperlukan 2 titik (awal dan tujuan) untuk menghitung rute.',
      );
    }

    final coordsSegment = waypoints
        .map(
          (p) =>
              '${p.longitude.toStringAsFixed(5)},${p.latitude.toStringAsFixed(5)}',
        )
        .join(';');

    final cached = _cache[coordsSegment];
    if (cached != null) return cached;

    final uri = Uri.https(
      'router.project-osrm.org',
      '/route/v1/driving/$coordsSegment',
      {
        'overview': 'full',
        'geometries': 'geojson',
        'steps': 'false',
      },
    );

    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw AppException(
          'Gagal memuat rute perjalanan (HTTP ${response.statusCode}).',
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final routes = (json['routes'] as List?) ?? const [];
      if (routes.isEmpty) {
        throw const AppException(
          'Rute jalan tidak ditemukan antara titik yang dipilih.',
        );
      }

      final firstRoute = routes.first as Map<String, dynamic>;
      final distanceMeters = ((firstRoute['distance'] as num?) ?? 0).toDouble();
      final durationSeconds =
          ((firstRoute['duration'] as num?) ?? 0).toDouble();
      final geometry =
          (firstRoute['geometry'] as Map<String, dynamic>?) ?? const {};
      final rawCoords = (geometry['coordinates'] as List?) ?? const [];

      final polyline = rawCoords.map((pair) {
        final list = pair as List<dynamic>;
        final lon = (list[0] as num).toDouble();
        final lat = (list[1] as num).toDouble();
        return LatLng(lat, lon);
      }).toList();

      final result = RouteResultModel(
        distanceKm: distanceMeters / 1000.0,
        durationMinutes: durationSeconds / 60.0,
        polylinePoints: polyline,
      );

      _cache[coordsSegment] = result;
      return result;
    } on SocketException {
      throw const AppException(
        'Tidak ada koneksi internet. Rute perjalanan tidak dapat dimuat.',
      );
    } on TimeoutException {
      throw const AppException(
        'Layanan rute membutuhkan waktu terlalu lama. Silakan coba lagi.',
      );
    }
  }
}
