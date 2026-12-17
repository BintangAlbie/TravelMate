import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../../core/errors/app_exception.dart';
import '../../../data/models/api_models.dart';
import '../../../data/services/geocoding_service.dart';
import '../../../data/services/location_service.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../theme/app_theme.dart';

/// Hasil pemilihan titik lokasi dari peta interaktif.
class PickedMapLocation {
  const PickedMapLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
  });

  final double latitude;
  final double longitude;
  final String address;
}

/// Layar pemilih titik lokasi di peta OpenStreetMap dengan reverse geocoding
/// otomatis untuk mengisi alamat lengkap + koordinat.
class MapLocationPickerScreen extends StatefulWidget {
  const MapLocationPickerScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialAddress,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialAddress;

  @override
  State<MapLocationPickerScreen> createState() =>
      _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState extends State<MapLocationPickerScreen> {
  final _mapController = MapController();
  final _geocoding = GeocodingService();
  final _searchCtrl = TextEditingController();

  late LatLng _selectedPoint;
  String _resolvedAddress = '';
  bool _resolvingAddress = false;
  bool _searching = false;
  bool _locatingGps = false;
  List<GeocodingResultModel> _searchResults = const [];
  Timer? _debounce;
  int _lookupToken = 0;

  @override
  void initState() {
    super.initState();
    final hasInitial =
        widget.initialLatitude != null && widget.initialLongitude != null;
    _selectedPoint = hasInitial
        ? LatLng(widget.initialLatitude!, widget.initialLongitude!)
        : const LatLng(-6.9025, 107.6188);
    _resolvedAddress = widget.initialAddress?.trim() ?? '';

    if (_resolvedAddress.isEmpty) {
      _resolveAddressFor(_selectedPoint);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _selectPoint(LatLng point, {bool moveMap = false, double? zoom}) {
    setState(() {
      _selectedPoint = point;
      _searchResults = const [];
    });
    if (moveMap) {
      _mapController.move(point, zoom ?? 15);
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _resolveAddressFor(point);
    });
  }

  Future<void> _resolveAddressFor(LatLng point) async {
    final token = ++_lookupToken;
    if (mounted) setState(() => _resolvingAddress = true);

    try {
      final address = await _geocoding.reverseGeocode(
        latitude: point.latitude,
        longitude: point.longitude,
      );
      if (!mounted || token != _lookupToken) return;
      setState(() {
        _resolvedAddress = address;
        _resolvingAddress = false;
      });
    } on AppException catch (e) {
      if (!mounted || token != _lookupToken) return;
      setState(() {
        _resolvingAddress = false;
        if (_resolvedAddress.isEmpty) {
          _resolvedAddress =
              '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';
        }
      });
      GlassToast.show(
        context,
        message: e.message,
        type: GlassToastType.warning,
      );
    } catch (_) {
      if (!mounted || token != _lookupToken) return;
      setState(() => _resolvingAddress = false);
    }
  }

  Future<void> _searchPlace() async {
    dismissKeyboard();
    final q = _searchCtrl.text.trim();
    if (q.length < 3) {
      GlassToast.show(
        context,
        message: 'Ketik minimal 3 huruf untuk mencari lokasi.',
        type: GlassToastType.info,
      );
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await _geocoding.searchLocation(q);
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _searching = false;
      });
      if (results.isEmpty) {
        GlassToast.show(
          context,
          message: 'Lokasi tidak ditemukan. Coba ketik nama daerah atau jalan.',
          type: GlassToastType.info,
        );
      }
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _searching = false);
      GlassToast.show(context, message: e.message, type: GlassToastType.error);
    }
  }

  Future<void> _jumpToMyGps() async {
    if (_locatingGps) return;
    dismissKeyboard();
    setState(() => _locatingGps = true);

    final result = await LocationService.getCurrentLocation();
    if (!mounted) return;
    setState(() => _locatingGps = false);

    if (!result.isSuccess) {
      await LocationService.showFailureFeedback(context, result);
      return;
    }

    final pos = result.position!;
    final point = LatLng(pos.latitude, pos.longitude);
    _selectPoint(point, moveMap: true, zoom: 16);
    GlassToast.show(
      context,
      message: result.isCachedFallback
          ? 'Peta diarahkan ke lokasi terakhir perangkat.'
          : 'Peta diarahkan ke lokasi GPS kamu.',
      type: GlassToastType.success,
    );
  }

  void _confirmSelection() {
    final finalAddress = _resolvedAddress.trim().isNotEmpty
        ? _resolvedAddress.trim()
        : '${_selectedPoint.latitude.toStringAsFixed(5)}, ${_selectedPoint.longitude.toStringAsFixed(5)}';
    Navigator.of(context).pop(
      PickedMapLocation(
        latitude: _selectedPoint.latitude,
        longitude: _selectedPoint.longitude,
        address: finalAddress,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: const Text('Pilih Lokasi di Peta'),
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: palette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          GlassIconButton(
            icon: _locatingGps
                ? const CupertinoActivityIndicator(radius: 9)
                : Icon(
                    CupertinoIcons.location_fill,
                    color: palette.textPrimary,
                  ),
            onPressed: _locatingGps ? null : _jumpToMyGps,
          ),
        ],
      ),
      body: Column(
        children: [
          // Bilah pencarian lokasi di atas peta
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.md,
              AppSpace.sm,
              AppSpace.md,
              AppSpace.sm,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GlassTextField(
                        controller: _searchCtrl,
                        surfaceStyle: GlassSurfaceStyle.solid,
                        placeholder: 'Cari nama tempat, desa, atau kota...',
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _searchPlace(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CupertinoButton(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      onPressed: _searching ? null : _searchPlace,
                      child: _searching
                          ? CupertinoActivityIndicator(color: palette.onAccent)
                          : Icon(
                              CupertinoIcons.search,
                              color: palette.onAccent,
                              size: 18,
                            ),
                    ),
                  ],
                ),
                if (_searchResults.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 160),
                    child: Container(
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        border: Border.all(color: palette.border),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _searchResults.length,
                        separatorBuilder: (_, _) => Container(
                          height: 1,
                          color: palette.border,
                        ),
                        itemBuilder: (ctx, idx) {
                          final item = _searchResults[idx];
                          return CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            alignment: Alignment.centerLeft,
                            onPressed: () {
                              setState(() {
                                _selectedPoint = item.latLng;
                                _resolvedAddress = item.displayName;
                                _searchResults = const [];
                                _resolvingAddress = false;
                              });
                              _mapController.move(item.latLng, 15);
                            },
                            child: Text(
                              item.displayName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 13,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Peta interaktif — ketuk titik mana saja untuk memindahkan pin
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _selectedPoint,
                    initialZoom: 14,
                    onTap: (_, point) {
                      dismissKeyboard();
                      _selectPoint(point);
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.uas',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _selectedPoint,
                          width: 44,
                          height: 44,
                          alignment: Alignment.topCenter,
                          child: Icon(
                            CupertinoIcons.location_solid,
                            size: 40,
                            color: palette.accent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 10,
                  left: 16,
                  right: 16,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.border),
                      ),
                      child: Text(
                        'Ketuk titik di peta untuk memilih lokasi wisata',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Panel alamat otomatis + tombol konfirmasi
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.md,
                AppSpace.md,
                AppSpace.md,
              ),
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(top: BorderSide(color: palette.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.map_pin_ellipse,
                        size: 16,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'ALAMAT TERPILIH',
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_selectedPoint.latitude.toStringAsFixed(5)}, ${_selectedPoint.longitude.toStringAsFixed(5)}',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (_resolvingAddress)
                    Row(
                      children: [
                        CupertinoActivityIndicator(
                          radius: 8,
                          color: palette.accent,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Membaca alamat lengkap dari titik peta...',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      _resolvedAddress.isEmpty
                          ? 'Ketuk peta untuk mengambil alamat otomatis.'
                          : _resolvedAddress,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  const SizedBox(height: AppSpace.sm),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      onPressed: _resolvingAddress ? null : _confirmSelection,
                      child: Text(
                        'Gunakan Lokasi Ini',
                        style: TextStyle(
                          color: palette.onAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
