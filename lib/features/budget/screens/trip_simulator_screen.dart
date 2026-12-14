import 'package:flutter/cupertino.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/sc3_calculator.dart';
import '../../../data/models/api_models.dart';
import '../../../data/models/destination_model.dart';
import '../../../data/services/geocoding_service.dart';
import '../../../data/services/route_service.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../explore/providers/destination_provider.dart';
import '../../wallet/screens/wallet_topup_screen.dart';

/// Simulasi Perjalanan & Kalkulator Matematika SC3 Lengkap untuk Wisatawan.
class TripSimulatorScreen extends StatefulWidget {
  const TripSimulatorScreen({
    super.key,
    this.initialDestination,
  });

  final DestinationModel? initialDestination;

  @override
  State<TripSimulatorScreen> createState() => _TripSimulatorScreenState();
}

class _TripSimulatorScreenState extends State<TripSimulatorScreen> {
  final _geocodingService = GeocodingService();
  final _routeService = RouteService();

  final _originSearchCtrl = TextEditingController();
  final _fuelPriceCtrl = TextEditingController(text: '10000');
  final _tollParkingCtrl = TextEditingController(text: '50000');
  final _participantsCtrl = TextEditingController(text: '2');
  final _daysCtrl = TextEditingController(text: '1');
  final _ticketPriceCtrl = TextEditingController(text: '25000');
  final _foodPerPersonDayCtrl = TextEditingController(text: '75000');
  final _hotelPerNightCtrl = TextEditingController(text: '0');
  final _roomsCtrl = TextEditingController(text: '1');
  final _targetBudgetCtrl = TextEditingController(text: '1000000');

  String _originLabel = 'Jakarta Pusat (Default)';
  double _originLat = -6.1754;
  double _originLon = 106.8272;

  String _destLabel = 'Curug / Destinasi Tujuan (Bandung)';
  double _destLat = -6.9025;
  double _destLon = 107.6188;
  String? _selectedDestId;

  VehiclePreset _vehicle = VehiclePreset.mobil;
  bool _isRoundTrip = true;
  bool _loadingRoad = false;
  bool _searchingOrigin = false;
  RouteResultModel? _osrmResult;
  List<GeocodingResultModel> _originSuggestions = const [];

  @override
  void initState() {
    super.initState();
    final initDest = widget.initialDestination;
    if (initDest != null) {
      _applyDestination(initDest);
    }
  }

  void _applyDestination(DestinationModel dest) {
    _selectedDestId = dest.id;
    _destLabel = dest.name;
    _destLat = dest.latitude;
    _destLon = dest.longitude;
    _ticketPriceCtrl.text = dest.ticketPrice.toStringAsFixed(0);
    _osrmResult = null;
  }

  @override
  void dispose() {
    _originSearchCtrl.dispose();
    _fuelPriceCtrl.dispose();
    _tollParkingCtrl.dispose();
    _participantsCtrl.dispose();
    _daysCtrl.dispose();
    _ticketPriceCtrl.dispose();
    _foodPerPersonDayCtrl.dispose();
    _hotelPerNightCtrl.dispose();
    _roomsCtrl.dispose();
    _targetBudgetCtrl.dispose();
    super.dispose();
  }

  Future<void> _useGpsOrigin() async {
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
          message: 'Izin GPS ditolak. Kamu bisa mencari kota asal lewat kolom pencarian.',
          type: GlassToastType.warning,
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _originLat = pos.latitude;
        _originLon = pos.longitude;
        _originLabel =
            'Lokasi GPS Saya (${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)})';
        _osrmResult = null;
      });
      GlassToast.show(
        context,
        message: 'Titik awal diperbarui ke lokasi GPS kamu.',
        type: GlassToastType.success,
      );
    } catch (_) {
      if (!mounted) return;
      GlassToast.show(
        context,
        message: 'Gagal membaca GPS perangkat.',
        type: GlassToastType.error,
      );
    }
  }

  Future<void> _searchOriginCity() async {
    final q = _originSearchCtrl.text.trim();
    if (q.length < 3) return;
    setState(() => _searchingOrigin = true);
    try {
      final results = await _geocodingService.searchLocation(q);
      if (!mounted) return;
      setState(() {
        _originSuggestions = results;
        _searchingOrigin = false;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _searchingOrigin = false);
      GlassToast.show(context, message: e.message, type: GlassToastType.error);
    }
  }

  Future<void> _fetchOsrmRoadDistance() async {
    setState(() => _loadingRoad = true);
    try {
      final res = await _routeService.fetchDrivingRoute([
        LatLng(_originLat, _originLon),
        LatLng(_destLat, _destLon),
      ]);
      if (!mounted) return;
      setState(() {
        _osrmResult = res;
        _loadingRoad = false;
      });
      GlassToast.show(
        context,
        message:
            'Jarak tempuh jalan: ${AppFormatters.distanceKm(res.distanceKm)}',
        type: GlassToastType.success,
      );
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _loadingRoad = false);
      GlassToast.show(context, message: e.message, type: GlassToastType.error);
    }
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.replaceAll('.', '').replaceAll(',', '.').trim()) ??
      0;

  int _intNum(TextEditingController c, {int min = 0}) {
    final val = int.tryParse(c.text.trim()) ?? min;
    return val < min ? min : val;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final destinations = context.watch<DestinationProvider>().allDestinations;
    final userBalance = context.watch<AuthProvider>().currentUser?.balance ?? 0;

    // 1. Jarak Haversine (garis lurus) & Jarak Efektif (OSRM jika tersedia)
    final haversineOneWay = Sc3Calculator.calculateHaversineDistanceKm(
      startLat: _originLat,
      startLon: _originLon,
      endLat: _destLat,
      endLon: _destLon,
    );
    final baseOneWayKm = _osrmResult?.distanceKm ?? haversineOneWay;
    final totalDistanceKm = Sc3Calculator.calculateEffectiveDistanceKm(
      oneWayDistanceKm: baseOneWayKm,
      isRoundTrip: _isRoundTrip,
    );

    // 2. Waktu Matematis & ETA
    final oneWayMathHours = Sc3Calculator.calculateMathematicalTravelTimeHours(
      distanceKm: baseOneWayKm,
      speedKmh: _vehicle.averageSpeedKmh,
    );
    final eta = Sc3Calculator.calculateEstimatedArrivalTime(
      departureTime: DateTime.now(),
      distanceKm: baseOneWayKm,
      speedKmh: _vehicle.averageSpeedKmh,
    );
    final etaText =
        '${eta.hour.toString().padLeft(2, '0')}:${eta.minute.toString().padLeft(2, '0')}';

    // 3. Kebutuhan BBM & Biaya Transportasi
    final fuelPrice = _num(_fuelPriceCtrl);
    final tollParking = _num(_tollParkingCtrl);
    final fuelLiters = Sc3Calculator.calculateFuelLitersNeeded(
      totalDistanceKm: totalDistanceKm,
      kmPerLiter: _vehicle.kmPerLiter,
    );
    final transportCost = Sc3Calculator.calculateFuelTransportCost(
      totalDistanceKm: totalDistanceKm,
      kmPerLiter: _vehicle.kmPerLiter,
      fuelPricePerLiter: fuelPrice < 0 ? 0 : fuelPrice,
      tollAndParking: tollParking < 0 ? 0 : tollParking,
    );

    // 4. Biaya Tiket, Penginapan, Makanan, dan Total Paket
    final participants = _intNum(_participantsCtrl, min: 1);
    final days = _intNum(_daysCtrl, min: 1);
    final nights = days > 1 ? days - 1 : 0;
    final rooms = _intNum(_roomsCtrl, min: 1);
    final ticketPrice = _num(_ticketPriceCtrl);
    final foodPerPersonDay = _num(_foodPerPersonDayCtrl);
    final hotelPerNight = _num(_hotelPerNightCtrl);
    final targetBudget = _num(_targetBudgetCtrl);

    final ticketCost = Sc3Calculator.calculateTicketCost(
      ticketPrice: ticketPrice < 0 ? 0 : ticketPrice,
      visitorCount: participants,
    );
    final accommodationCost = Sc3Calculator.calculateAccommodationCost(
      pricePerNight: hotelPerNight < 0 ? 0 : hotelPerNight,
      nights: nights,
      rooms: rooms,
    );
    final double foodCost =
        (foodPerPersonDay < 0 ? 0.0 : foodPerPersonDay) * participants * days;

    final totalPackage = Sc3Calculator.calculateTotalTripCost(
      transportasi: transportCost,
      penginapan: accommodationCost,
      tiketWisata: ticketCost,
      makanan: foodCost,
      belanja: 0,
      biayaTambahan: 0,
    );
    final splitPerPerson = Sc3Calculator.calculateCostPerPerson(
      totalCost: totalPackage,
      participantCount: participants,
    );
    final remaining = Sc3Calculator.calculateRemainingBudget(
      totalBudget: targetBudget < 0 ? 0 : targetBudget,
      actualExpense: totalPackage,
    );
    final usagePct = Sc3Calculator.calculateBudgetUsagePercentage(
      actualExpense: totalPackage,
      totalBudget: targetBudget < 0 ? 0 : targetBudget,
    );
    final health = Sc3Calculator.evaluateBudgetStatus(
      actualExpense: totalPackage,
      totalBudget: targetBudget < 0 ? 0 : targetBudget,
    );
    final dailyAllowance = Sc3Calculator.calculateDailyBudgetAllowance(
      remainingBudget: remaining,
      durationDays: days,
    );

    // 5. Rekomendasi Multi-Kriteria (SAW) dari titik awal user
    final worthItRanking = Sc3Calculator.rankDestinationsMultiCriteria(
      destinations: destinations,
      originLat: _originLat,
      originLon: _originLon,
    );

    final saldoCukup = userBalance >= splitPerPerson;

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: const Text('Simulasi Biaya & Jarak'),
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: palette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          GlassIconButton(
            icon: Icon(CupertinoIcons.location_fill, color: palette.textPrimary),
            onPressed: _useGpsOrigin,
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
          // Kartu Ringkasan Output Utama (Real-Time)
          Container(
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: palette.accent,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'ESTIMASI TOTAL PAKET',
                      style: TextStyle(
                        color: palette.onAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const Spacer(),
                    StatusBadge.budgetHealth(health, palette),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.currency(totalPackage),
                  style: TextStyle(
                    color: palette.onAccent,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Patungan / Orang ($participants org): ${AppFormatters.currency(splitPerPerson)}',
                  style: TextStyle(
                    color: palette.onAccent,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '$_originLabel → $_destLabel',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: palette.onAccent, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          // Rincian Jarak, BBM, Waktu, ETA, dan Saldo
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
                  'Rincian Estimasi Perjalanan',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _RowVal(
                  palette: palette,
                  label: 'Jarak Garis Lurus',
                  value: AppFormatters.distanceKm(haversineOneWay),
                ),
                if (_osrmResult != null)
                  _RowVal(
                    palette: palette,
                    label: 'Jarak Tempuh Jalan',
                    value: AppFormatters.distanceKm(_osrmResult!.distanceKm),
                  ),
                _RowVal(
                  palette: palette,
                  label: _isRoundTrip
                      ? 'Total Jarak Pulang-Pergi (×2)'
                      : 'Total Jarak Sekali Jalan',
                  value: AppFormatters.distanceKm(totalDistanceKm),
                ),
                _RowVal(
                  palette: palette,
                  label:
                      'Waktu Tempuh (${_vehicle.averageSpeedKmh.round()} km/j) • ETA',
                  value:
                      '${AppFormatters.durationFromHours(oneWayMathHours)} (tiba ~$etaText)',
                ),
                if (_osrmResult != null)
                  _RowVal(
                    palette: palette,
                    label: 'Estimasi Waktu Tempuh',
                    value: AppFormatters.durationFromMinutes(
                      _osrmResult!.durationMinutes.round(),
                    ),
                  ),
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  color: palette.border,
                ),
                _RowVal(
                  palette: palette,
                  label:
                      'Kebutuhan BBM (${_vehicle.kmPerLiter.round()} km/L)',
                  value: '${fuelLiters.toStringAsFixed(1)} liter',
                ),
                _RowVal(
                  palette: palette,
                  label: 'Biaya Transportasi (BBM + Tol/Parkir)',
                  value: AppFormatters.currency(transportCost),
                ),
                _RowVal(
                  palette: palette,
                  label: 'Biaya Tiket ($participants org)',
                  value: AppFormatters.currency(ticketCost),
                ),
                _RowVal(
                  palette: palette,
                  label: 'Biaya Makan ($days hari)',
                  value: AppFormatters.currency(foodCost),
                ),
                if (accommodationCost > 0)
                  _RowVal(
                    palette: palette,
                    label: 'Biaya Penginapan ($nights malam)',
                    value: AppFormatters.currency(accommodationCost),
                  ),
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  color: palette.border,
                ),
                _RowVal(
                  palette: palette,
                  label: 'Sisa Anggaran (${AppFormatters.percentage(usagePct)})',
                  value: AppFormatters.currency(remaining),
                  danger: remaining < 0,
                ),
                _RowVal(
                  palette: palette,
                  label: 'Batas Belanja Harian ($days hari)',
                  value: AppFormatters.currency(dailyAllowance),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: saldoCukup
                        ? palette.surfaceMuted
                        : palette.warningSurface,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          saldoCukup
                              ? 'Saldo TravelMate (${AppFormatters.currency(userBalance)}) cukup untuk porsi patungan per orang.'
                              : 'Saldo (${AppFormatters.currency(userBalance)}) kurang ${AppFormatters.currency(splitPerPerson - userBalance)} untuk patungan per orang.',
                          style: TextStyle(
                            color: saldoCukup
                                ? palette.textPrimary
                                : palette.onWarningSurface,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (!saldoCukup)
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(28, 28),
                          onPressed: () {
                            Navigator.of(context).push(
                              CupertinoPageRoute<void>(
                                builder: (_) => const WalletTopUpScreen(),
                              ),
                            );
                          },
                          child: Text(
                            'Top-Up →',
                            style: TextStyle(
                              color: palette.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: CupertinoButton(
                    color: palette.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    onPressed: _loadingRoad ? null : _fetchOsrmRoadDistance,
                    child: _loadingRoad
                        ? const CupertinoActivityIndicator()
                        : Text(
                            'Hitung Jarak & Rute Jalan',
                            style: TextStyle(
                              color: palette.accent,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.md),
          // Pengaturan Titik Awal & Tujuan
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'TITIK AWAL & DESTINASI TUJUAN',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpace.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: GlassTextField(
                            controller: _originSearchCtrl,
                            placeholder: 'Cari kota titik awal...',
                            onSubmitted: (_) => _searchOriginCity(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CupertinoButton(
                          color: palette.accent,
                          borderRadius:
                              BorderRadius.circular(AppRadius.control),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          onPressed: _searchingOrigin ? null : _searchOriginCity,
                          child: _searchingOrigin
                              ? CupertinoActivityIndicator(
                                  color: palette.onAccent,
                                )
                              : Icon(
                                  CupertinoIcons.search,
                                  color: palette.onAccent,
                                  size: 18,
                                ),
                        ),
                      ],
                    ),
                    if (_originSuggestions.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      for (final s in _originSuggestions)
                        GlassListTile(
                          title: Text(
                            s.displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 12,
                            ),
                          ),
                          onTap: () {
                            setState(() {
                              _originLat = s.latitude;
                              _originLon = s.longitude;
                              _originLabel =
                                  s.displayName.split(',').take(2).join(', ');
                              _originSuggestions = const [];
                              _originSearchCtrl.clear();
                              _osrmResult = null;
                            });
                          },
                        ),
                    ],
                    if (destinations.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Pilih Destinasi Tujuan dari Katalog:',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 38,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final d in destinations)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: GlassToggle.button(
                                  value: _selectedDestId == d.id,
                                  surfaceStyle: GlassSurfaceStyle.solid,
                                  label: d.name,
                                  activeColor: palette.accent,
                                  onChanged: (_) =>
                                      setState(() => _applyDestination(d)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          // Parameter Kendaraan & Biaya
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'KENDARAAN & PARAMETER BIAYA',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpace.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final v in VehiclePreset.values)
                          GlassToggle.button(
                            value: _vehicle == v,
                            surfaceStyle: GlassSurfaceStyle.solid,
                            label: '${v.label} (${v.kmPerLiter.round()} km/L)',
                            activeColor: palette.accent,
                            onChanged: (_) => setState(() => _vehicle = v),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Hitung Pulang-Pergi (PP ×2)',
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        GlassSwitch(
                          value: _isRoundTrip,
                          onChanged: (v) => setState(() => _isRoundTrip = v),
                          activeColor: palette.accent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: GlassTextField(
                            controller: _fuelPriceCtrl,
                            placeholder: 'BBM/Liter (Rp)',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GlassTextField(
                            controller: _tollParkingCtrl,
                            placeholder: 'Tol & Parkir (Rp)',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: GlassTextField(
                            controller: _participantsCtrl,
                            placeholder: 'Peserta (org)',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GlassTextField(
                            controller: _daysCtrl,
                            placeholder: 'Durasi (hari)',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: GlassTextField(
                            controller: _ticketPriceCtrl,
                            placeholder: 'Tiket/org (Rp)',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GlassTextField(
                            controller: _foodPerPersonDayCtrl,
                            placeholder: 'Makan/org/hari',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: GlassTextField(
                            controller: _hotelPerNightCtrl,
                            placeholder: 'Hotel/malam (Rp)',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GlassTextField(
                            controller: _targetBudgetCtrl,
                            placeholder: 'Target Anggaran',
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (worthItRanking.isNotEmpty) ...[
            const SizedBox(height: AppSpace.md),
            GlassGroupedSection(
              surfaceStyle: GlassSurfaceStyle.solid,
              header: Text(
                'REKOMENDASI TERBAIK UNTUKMU',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              children: [
                for (final item in worthItRanking.take(3))
                  GlassListTile(
                    title: Text(
                      item.destination.name,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${AppFormatters.distanceKm(item.distanceKm)} • '
                      '${AppFormatters.currency(item.destination.ticketPrice)} • '
                      '★ ${item.destination.rating.toStringAsFixed(1)}',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: StatusBadge(
                      label: 'Skor ${item.score.toStringAsFixed(0)}',
                      backgroundColor: palette.accent,
                      foregroundColor: palette.onAccent,
                    ),
                    onTap: () =>
                        setState(() => _applyDestination(item.destination)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RowVal extends StatelessWidget {
  const _RowVal({
    required this.palette,
    required this.label,
    required this.value,
    this.danger = false,
  });

  final AppPalette palette;
  final String label;
  final String value;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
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
              color: danger ? palette.danger : palette.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
