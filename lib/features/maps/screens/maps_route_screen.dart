import 'package:flutter/cupertino.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/sc3_calculator.dart';
import '../../../data/models/api_models.dart';
import '../../../data/services/geocoding_service.dart';
import '../../../data/services/route_service.dart';
import '../../../theme/app_theme.dart';
import '../../explore/providers/destination_provider.dart';

class MapWaypoint {
  const MapWaypoint({required this.label, required this.point});

  final String label;
  final LatLng point;
}

class MapsRouteScreen extends StatefulWidget {
  const MapsRouteScreen({
    super.key,
    this.initialWaypoints = const [],
  });

  final List<MapWaypoint> initialWaypoints;

  @override
  State<MapsRouteScreen> createState() => _MapsRouteScreenState();
}

class _MapsRouteScreenState extends State<MapsRouteScreen> {
  final _mapController = MapController();
  final _geocodingService = GeocodingService();
  final _routeService = RouteService();
  final _searchController = TextEditingController();
  final _speedController = TextEditingController(
    text: AppConstants.defaultAverageSpeedKmh.toStringAsFixed(0),
  );
  final _rateController = TextEditingController(
    text: AppConstants.defaultTransportRatePerKm.toStringAsFixed(0),
  );

  late List<MapWaypoint> _waypoints;
  List<GeocodingResultModel> _searchResults = const [];
  RouteResultModel? _osrmRoute;
  bool _loadingRoute = false;
  bool _searching = false;
  String? _routeError;

  @override
  void initState() {
    super.initState();
    _waypoints = widget.initialWaypoints.isNotEmpty
        ? List<MapWaypoint>.from(widget.initialWaypoints)
        : const [
            MapWaypoint(
              label: 'Titik Awal (Monas, Jakarta)',
              point: LatLng(-6.1754, 106.8272),
            ),
            MapWaypoint(
              label: 'Tujuan (Gedung Sate, Bandung)',
              point: LatLng(-6.9025, 107.6188),
            ),
          ];
    if (_waypoints.length >= 2) {
      _calculateRoute();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _speedController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  double get _haversineTotalKm {
    if (_waypoints.length < 2) return 0;
    double total = 0;
    for (var i = 0; i < _waypoints.length - 1; i++) {
      total += Sc3Calculator.calculateHaversineDistanceKm(
        startLat: _waypoints[i].point.latitude,
        startLon: _waypoints[i].point.longitude,
        endLat: _waypoints[i + 1].point.latitude,
        endLon: _waypoints[i + 1].point.longitude,
      );
    }
    return total;
  }

  Future<void> _calculateRoute() async {
    if (_waypoints.length < 2) {
      setState(() {
        _osrmRoute = null;
        _routeError = 'Tambahkan minimal 2 titik untuk menghitung rute jalan.';
      });
      return;
    }
    setState(() {
      _loadingRoute = true;
      _routeError = null;
    });
    try {
      final result = await _routeService.fetchDrivingRoute(
        _waypoints.map((w) => w.point).toList(),
      );
      if (!mounted) return;
      setState(() {
        _osrmRoute = result;
        _loadingRoute = false;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _osrmRoute = null;
        _routeError = e.message;
        _loadingRoute = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _osrmRoute = null;
        _routeError = 'Gagal memuat rute perjalanan. Periksa koneksi internetmu.';
        _loadingRoute = false;
      });
    }
  }

  Future<void> _setStartToUserLocation() async {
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
          message: 'Izin lokasi diperlukan untuk memakai GPS sebagai titik awal.',
          type: GlassToastType.warning,
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      final point = LatLng(pos.latitude, pos.longitude);
      setState(() {
        final gpsWaypoint = MapWaypoint(label: 'Lokasi Saya (GPS)', point: point);
        if (_waypoints.isEmpty) {
          _waypoints.add(gpsWaypoint);
        } else {
          _waypoints[0] = gpsWaypoint;
        }
      });
      _mapController.move(point, 11);
      await _calculateRoute();
    } catch (_) {
      if (!mounted) return;
      GlassToast.show(
        context,
        message: 'Gagal membaca koordinat GPS perangkat.',
        type: GlassToastType.error,
      );
    }
  }

  Future<void> _searchPlace() async {
    final query = _searchController.text.trim();
    if (query.length < 3) return;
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
    final catalogDestinations =
        context.watch<DestinationProvider>().allDestinations;
    final speedKmh =
        double.tryParse(_speedController.text.trim()) ??
        AppConstants.defaultAverageSpeedKmh;
    final ratePerKm =
        double.tryParse(_rateController.text.trim()) ??
        AppConstants.defaultTransportRatePerKm;

    final haversineKm = _haversineTotalKm;
    final effectiveDistanceForCalc = _osrmRoute?.distanceKm ?? haversineKm;
    final mathHours = speedKmh > 0
        ? Sc3Calculator.calculateMathematicalTravelTimeHours(
            distanceKm: effectiveDistanceForCalc,
            speedKmh: speedKmh,
          )
        : 0.0;
    final transportEstimate = Sc3Calculator.calculateTransportCost(
      distanceKm: effectiveDistanceForCalc,
      ratePerKm: ratePerKm < 0 ? 0 : ratePerKm,
    );

    final initialCenter = _waypoints.isNotEmpty
        ? _waypoints.first.point
        : const LatLng(-6.2088, 106.8456);

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: const Text('Peta & Rute'),
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: palette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          GlassIconButton(
            icon: Icon(CupertinoIcons.location_fill, color: palette.textPrimary),
            onPressed: _setStartToUserLocation,
          ),
          GlassIconButton(
            icon: Icon(CupertinoIcons.refresh, color: palette.textPrimary),
            onPressed: _calculateRoute,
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
          // Pencarian lokasi via Nominatim
          Row(
            children: [
              Expanded(
                child: GlassTextField(
                  controller: _searchController,
                  surfaceStyle: GlassSurfaceStyle.solid,
                  placeholder: 'Cari & tambah lokasi tujuan...',
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _searchPlace(),
                ),
              ),
              const SizedBox(width: 8),
              CupertinoButton(
                color: palette.accent,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onPressed: _searching ? null : _searchPlace,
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
                'PILIH LOKASI UNTUK DITAMBAHKAN',
                style: TextStyle(color: palette.textSecondary, fontSize: 12),
              ),
              children: [
                for (final item in _searchResults)
                  GlassListTile(
                    title: Text(
                      item.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.textPrimary, fontSize: 13),
                    ),
                    trailing: Icon(CupertinoIcons.plus_circle, color: palette.accent),
                    onTap: () {
                      setState(() {
                        _waypoints.add(
                          MapWaypoint(
                            label: item.displayName.split(',').first,
                            point: item.latLng,
                          ),
                        );
                        _searchResults = const [];
                        _searchController.clear();
                      });
                      _mapController.move(item.latLng, 11);
                      _calculateRoute();
                    },
                  ),
              ],
            ),
          ],
          if (catalogDestinations.isNotEmpty) ...[
            const SizedBox(height: AppSpace.sm),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final d in catalogDestinations)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GlassToggle.button(
                        value: _waypoints.any(
                          (w) =>
                              (w.point.latitude - d.latitude).abs() < 0.0005 &&
                              (w.point.longitude - d.longitude).abs() < 0.0005,
                        ),
                        surfaceStyle: GlassSurfaceStyle.solid,
                        label: '+ ${d.name}',
                        activeColor: palette.accent,
                        onChanged: (_) {
                          final pt = LatLng(d.latitude, d.longitude);
                          setState(() {
                            _waypoints.add(
                              MapWaypoint(label: d.name, point: pt),
                            );
                          });
                          _mapController.move(pt, 11);
                          _calculateRoute();
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpace.md),
          // Peta Interaktif OpenStreetMap + Polyline OSRM
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: SizedBox(
              height: 290,
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: initialCenter,
                  initialZoom: 8.5,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.uas',
                  ),
                  if (_osrmRoute != null &&
                      _osrmRoute!.polylinePoints.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _osrmRoute!.polylinePoints,
                          strokeWidth: 4.5,
                          color: palette.accent,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      for (var i = 0; i < _waypoints.length; i++)
                        Marker(
                          point: _waypoints[i].point,
                          width: 34,
                          height: 34,
                          child: Container(
                            decoration: BoxDecoration(
                              color: i == 0
                                  ? palette.textPrimary
                                  : palette.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: CupertinoColors.white,
                                width: 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: CupertinoColors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          // Kartu Hasil OSRM vs SC3 Haversine & Waktu Matematis
          Container(
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ringkasan Rute & Estimasi',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                if (_loadingRoute)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: CupertinoActivityIndicator(),
                  )
                else if (_routeError != null)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _routeError!,
                          style: TextStyle(color: palette.danger, fontSize: 13),
                        ),
                      ),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        onPressed: _calculateRoute,
                        child: Text(
                          'Coba Lagi',
                          style: TextStyle(color: palette.accent, fontSize: 13),
                        ),
                      ),
                    ],
                  )
                else if (_osrmRoute != null) ...[
                  _InfoRow(
                    palette: palette,
                    label: 'Jarak Tempuh Jalan',
                    value: AppFormatters.distanceKm(_osrmRoute!.distanceKm),
                  ),
                  _InfoRow(
                    palette: palette,
                    label: 'Estimasi Waktu Tempuh',
                    value: AppFormatters.durationFromMinutes(
                      _osrmRoute!.durationMinutes.round(),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Container(height: 1, color: palette.border),
                const SizedBox(height: 6),
                _InfoRow(
                  palette: palette,
                  label: 'Jarak Garis Lurus',
                  value: AppFormatters.distanceKm(haversineKm),
                ),
                Text(
                  'Jarak langsung antar titik di peta (lebih pendek dari rute jalan raya).',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                _InfoRow(
                  palette: palette,
                  label: 'Estimasi Waktu (Kecepatan Rata-rata)',
                  value: AppFormatters.durationFromHours(mathHours),
                ),
                _InfoRow(
                  palette: palette,
                  label: 'Estimasi Biaya Transportasi',
                  value: AppFormatters.currency(transportEstimate),
                ),
                const SizedBox(height: AppSpace.sm),
                Row(
                  children: [
                    Expanded(
                      child: GlassTextField(
                        controller: _speedController,
                        surfaceStyle: GlassSurfaceStyle.solid,
                        placeholder: 'Kecepatan (km/j)',
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlassTextField(
                        controller: _rateController,
                        surfaceStyle: GlassSurfaceStyle.solid,
                        placeholder: 'Tarif/km (Rp)',
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.md),
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'TITIK RUTE (${_waypoints.length})',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: [
              for (var i = 0; i < _waypoints.length; i++)
                GlassListTile(
                  leading: Text(
                    '${i + 1}.',
                    style: TextStyle(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  title: Text(
                    _waypoints[i].label,
                    style: TextStyle(color: palette.textPrimary, fontSize: 14),
                  ),
                  subtitle: Text(
                    '${_waypoints[i].point.latitude.toStringAsFixed(4)}, '
                    '${_waypoints[i].point.longitude.toStringAsFixed(4)}',
                    style: TextStyle(color: palette.textSecondary, fontSize: 12),
                  ),
                  trailing: _waypoints.length > 2
                      ? CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () {
                            setState(() => _waypoints.removeAt(i));
                            _calculateRoute();
                          },
                          child: Icon(
                            CupertinoIcons.trash,
                            size: 18,
                            color: palette.danger,
                          ),
                        )
                      : null,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.palette,
    required this.label,
    required this.value,
  });

  final AppPalette palette;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: palette.textSecondary, fontSize: 13),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
