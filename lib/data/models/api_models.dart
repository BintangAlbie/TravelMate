import 'package:latlong2/latlong.dart';

class DailyWeatherItem {
  const DailyWeatherItem({
    required this.date,
    required this.weatherCode,
    required this.tempMaxC,
    required this.tempMinC,
    this.rainProbabilityPercent,
  });

  final DateTime date;
  final int weatherCode;
  final double tempMaxC;
  final double tempMinC;
  final int? rainProbabilityPercent;
}

class WeatherForecastModel {
  const WeatherForecastModel({
    required this.latitude,
    required this.longitude,
    required this.temperatureC,
    required this.weatherCode,
    required this.windSpeedKmh,
    required this.daily,
    required this.fetchedAt,
    this.humidityPercent,
    this.rainProbabilityPercent,
    this.locationLabel,
  });

  final double latitude;
  final double longitude;
  final double temperatureC;
  final int weatherCode;
  final double windSpeedKmh;
  final int? humidityPercent;
  final int? rainProbabilityPercent;
  final List<DailyWeatherItem> daily;
  final DateTime fetchedAt;
  final String? locationLabel;

  String get conditionLabel => describeWeatherCode(weatherCode);

  static String describeWeatherCode(int code) {
    if (code == 0) return 'Cerah';
    if (code <= 3) return 'Berawan Sebagian';
    if (code == 45 || code == 48) return 'Berkabut';
    if (code >= 51 && code <= 57) return 'Gerimis';
    if (code >= 61 && code <= 67) return 'Hujan';
    if (code >= 71 && code <= 77) return 'Salju';
    if (code >= 80 && code <= 82) return 'Hujan Lebat';
    if (code >= 95) return 'Badai Petir';
    return 'Berawan';
  }
}

class GeocodingResultModel {
  const GeocodingResultModel({
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  final String displayName;
  final double latitude;
  final double longitude;

  LatLng get latLng => LatLng(latitude, longitude);
}

class RouteResultModel {
  const RouteResultModel({
    required this.distanceKm,
    required this.durationMinutes,
    required this.polylinePoints,
  });

  final double distanceKm;
  final double durationMinutes;
  final List<LatLng> polylinePoints;
}
