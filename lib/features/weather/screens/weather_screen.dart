import 'package:flutter/cupertino.dart';
import 'package:geolocator/geolocator.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/api_models.dart';
import '../../../data/services/geocoding_service.dart';
import '../../../data/services/weather_service.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../theme/app_theme.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({
    super.key,
    this.initialLatitude = -6.2088,
    this.initialLongitude = 106.8456,
    this.initialLabel = 'Jakarta, Indonesia',
  });

  final double initialLatitude;
  final double initialLongitude;
  final String initialLabel;

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final _weatherService = WeatherService();
  final _geocodingService = GeocodingService();
  final _searchController = TextEditingController();

  WeatherForecastModel? _forecast;
  List<GeocodingResultModel> _searchResults = const [];
  bool _loading = true;
  bool _searching = false;
  String? _error;
  late double _lat;
  late double _lon;
  late String _label;

  @override
  void initState() {
    super.initState();
    _lat = widget.initialLatitude;
    _lon = widget.initialLongitude;
    _label = widget.initialLabel;
    _loadWeather();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadWeather({bool forceRefresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _weatherService.fetchWeather(
        latitude: _lat,
        longitude: _lon,
        locationLabel: _label,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _forecast = data;
        _loading = false;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat data cuaca. Coba lagi beberapa saat.';
        _loading = false;
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        GlassToast.show(
          context,
          message: 'Izin lokasi ditolak. Kamu tetap bisa mencari kota manual.',
          type: GlassToastType.warning,
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      setState(() {
        _lat = pos.latitude;
        _lon = pos.longitude;
        _label =
            'Lokasi Saya (${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)})';
        _searchResults = const [];
      });
      await _loadWeather(forceRefresh: true);
    } catch (_) {
      if (!mounted) return;
      GlassToast.show(
        context,
        message: 'Tidak dapat membaca GPS perangkat saat ini.',
        type: GlassToastType.error,
      );
    }
  }

  Future<void> _searchCity() async {
    final query = _searchController.text.trim();
    if (query.length < 3) {
      GlassToast.show(
        context,
        message: 'Ketik minimal 3 huruf untuk mencari lokasi.',
        type: GlassToastType.info,
      );
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await _geocodingService.searchLocation(query);
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _searching = false;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _searching = false);
      GlassToast.show(context, message: e.message, type: GlassToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: const Text('Cuaca Wisata'),
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: palette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          GlassIconButton(
            icon: Icon(CupertinoIcons.location_fill, color: palette.textPrimary),
            onPressed: _useCurrentLocation,
          ),
          GlassIconButton(
            icon: Icon(CupertinoIcons.refresh, color: palette.textPrimary),
            onPressed: () => _loadWeather(forceRefresh: true),
          ),
        ],
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSpace.md,
          AppSpace.sm,
          AppSpace.md,
          AppSpace.xl,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: GlassTextField(
                  controller: _searchController,
                  surfaceStyle: GlassSurfaceStyle.solid,
                  placeholder: 'Cari kota atau destinasi...',
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _searchCity(),
                ),
              ),
              const SizedBox(width: 8),
              CupertinoButton(
                color: palette.accent,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onPressed: _searching ? null : _searchCity,
                child: _searching
                    ? CupertinoActivityIndicator(color: palette.onAccent)
                    : Icon(CupertinoIcons.search, color: palette.onAccent, size: 18),
              ),
            ],
          ),
          if (_searchResults.isNotEmpty) ...[
            const SizedBox(height: AppSpace.sm),
            GlassGroupedSection(
              surfaceStyle: GlassSurfaceStyle.solid,
              header: Text(
                'HASIL PENCARIAN LOKASI',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              children: [
                for (final item in _searchResults)
                  GlassListTile(
                    title: Text(
                      item.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.textPrimary, fontSize: 14),
                    ),
                    trailing: GlassListTile.chevron,
                    onTap: () {
                      setState(() {
                        _lat = item.latitude;
                        _lon = item.longitude;
                        _label = item.displayName.split(',').take(2).join(', ');
                        _searchResults = const [];
                      });
                      _loadWeather(forceRefresh: true);
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.md),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: LoadingStateView(
                message: 'Memuat prakiraan cuaca...',
              ),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: ErrorStateView(
                message: _error!,
                onRetry: () => _loadWeather(forceRefresh: true),
              ),
            )
          else if (_forecast != null)
            _WeatherBody(
              palette: palette,
              forecast: _forecast!,
              locationLabel: _label,
            ),
        ],
      ),
    );
  }
}

class _WeatherBody extends StatelessWidget {
  const _WeatherBody({
    required this.palette,
    required this.forecast,
    required this.locationLabel,
  });

  final AppPalette palette;
  final WeatherForecastModel forecast;
  final String locationLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: palette.accent,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                locationLabel,
                style: TextStyle(
                  color: palette.onAccent,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${forecast.temperatureC.toStringAsFixed(1)}°C',
                    style: TextStyle(
                      color: palette.onAccent,
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      forecast.conditionLabel,
                      style: TextStyle(
                        color: palette.onAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  Text(
                    'Angin: ${forecast.windSpeedKmh.toStringAsFixed(1)} km/j',
                    style: TextStyle(color: palette.onAccent, fontSize: 13),
                  ),
                  if (forecast.humidityPercent != null)
                    Text(
                      'Kelembapan: ${forecast.humidityPercent}%',
                      style: TextStyle(color: palette.onAccent, fontSize: 13),
                    ),
                  if (forecast.rainProbabilityPercent != null)
                    Text(
                      'Peluang hujan: ${forecast.rainProbabilityPercent}%',
                      style: TextStyle(color: palette.onAccent, fontSize: 13),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        Text(
          'Prakiraan 7 Hari ke Depan',
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          children: [
            for (final day in forecast.daily)
              GlassListTile(
                title: Text(
                  AppFormatters.date(day.date),
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${WeatherForecastModel.describeWeatherCode(day.weatherCode)}'
                  '${day.rainProbabilityPercent != null ? ' • Hujan ${day.rainProbabilityPercent}%' : ''}',
                  style: TextStyle(color: palette.textSecondary, fontSize: 13),
                ),
                trailing: Text(
                  '${day.tempMinC.round()}° / ${day.tempMaxC.round()}°C',
                  style: TextStyle(
                    color: palette.accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
