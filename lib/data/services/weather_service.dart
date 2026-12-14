import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/errors/app_exception.dart';
import '../models/api_models.dart';

/// Integrasi Public API nyata Open-Meteo (https://open-meteo.com/).
/// Menyediakan cache memori 15 menit agar tidak mengirim request berlebihan.
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, WeatherForecastModel> _cache = {};
  static const Duration _cacheTtl = Duration(minutes: 15);

  Future<WeatherForecastModel> fetchWeather({
    required double latitude,
    required double longitude,
    String? locationLabel,
    bool forceRefresh = false,
  }) async {
    final key =
        '${latitude.toStringAsFixed(2)},${longitude.toStringAsFixed(2)}';
    final cached = _cache[key];
    if (!forceRefresh &&
        cached != null &&
        DateTime.now().difference(cached.fetchedAt) < _cacheTtl) {
      return cached;
    }

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toStringAsFixed(4),
      'longitude': longitude.toStringAsFixed(4),
      'current':
          'temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'timezone': 'auto',
      'forecast_days': '7',
    });

    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw AppException(
          'Gagal memuat prakiraan cuaca (HTTP ${response.statusCode}).',
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final current = (json['current'] as Map<String, dynamic>?) ?? const {};
      final dailyJson = (json['daily'] as Map<String, dynamic>?) ?? const {};

      final times = List<String>.from((dailyJson['time'] as List?) ?? const []);
      final codes = List<num>.from(
        (dailyJson['weather_code'] as List?) ?? const [],
      );
      final maxTemps = List<num>.from(
        (dailyJson['temperature_2m_max'] as List?) ?? const [],
      );
      final minTemps = List<num>.from(
        (dailyJson['temperature_2m_min'] as List?) ?? const [],
      );
      final rainProbs = List<num?>.from(
        (dailyJson['precipitation_probability_max'] as List?) ?? const [],
      );

      final dailyItems = <DailyWeatherItem>[];
      for (var i = 0; i < times.length; i++) {
        dailyItems.add(
          DailyWeatherItem(
            date: DateTime.tryParse(times[i]) ?? DateTime.now(),
            weatherCode: i < codes.length ? codes[i].toInt() : 0,
            tempMaxC: i < maxTemps.length ? maxTemps[i].toDouble() : 0,
            tempMinC: i < minTemps.length ? minTemps[i].toDouble() : 0,
            rainProbabilityPercent:
                i < rainProbs.length ? rainProbs[i]?.toInt() : null,
          ),
        );
      }

      final result = WeatherForecastModel(
        latitude: latitude,
        longitude: longitude,
        temperatureC: ((current['temperature_2m'] as num?) ?? 0).toDouble(),
        weatherCode: ((current['weather_code'] as num?) ?? 0).toInt(),
        windSpeedKmh: ((current['wind_speed_10m'] as num?) ?? 0).toDouble(),
        humidityPercent: (current['relative_humidity_2m'] as num?)?.toInt(),
        rainProbabilityPercent:
            dailyItems.isNotEmpty ? dailyItems.first.rainProbabilityPercent : null,
        daily: dailyItems,
        fetchedAt: DateTime.now(),
        locationLabel: locationLabel,
      );

      _cache[key] = result;
      return result;
    } on SocketException {
      throw const AppException(
        'Tidak ada koneksi internet. Gagal mengambil data cuaca.',
      );
    } on TimeoutException {
      throw const AppException(
        'Permintaan cuaca terlalu lama. Silakan coba lagi.',
      );
    }
  }
}
