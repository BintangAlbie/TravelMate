import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/api_models.dart';
import '../../../data/services/weather_service.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../budget/screens/trip_simulator_screen.dart';
import '../../destination/screens/destination_detail_screen.dart';
import '../../explore/providers/destination_provider.dart';
import '../../maps/screens/maps_route_screen.dart';
import '../../trip/providers/trip_provider.dart';
import '../../trip/screens/trip_detail_screen.dart';
import '../../wallet/screens/wallet_topup_screen.dart';
import '../../weather/screens/weather_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onNavigateTab,
  });

  final ValueChanged<int> onNavigateTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _weatherService = WeatherService();
  WeatherForecastModel? _weather;
  bool _weatherLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDashboardWeather();
  }

  Future<void> _loadDashboardWeather() async {
    setState(() => _weatherLoading = true);
    try {
      final data = await _weatherService.fetchWeather(
        latitude: -6.2088,
        longitude: 106.8456,
        locationLabel: 'Jakarta',
      );
      if (!mounted) return;
      setState(() {
        _weather = data;
        _weatherLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _weatherLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final user = context.watch<AuthProvider>().currentUser;
    final destProvider = context.watch<DestinationProvider>();
    final tripProvider = context.watch<TripProvider>();
    final activeTrip = tripProvider.activeTrip;
    final cheapest = destProvider.cheapestRecommendation;
    final popular = destProvider.popularDestinations;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120,
      ),
      children: [
        Text(
          'HALO, ${(user?.name ?? 'WISATAWAN').toUpperCase()}',
          style: TextStyle(
            color: palette.accent,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Ke mana rencana perjalananmu berikutnya?',
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 25,
            fontWeight: FontWeight.w700,
            height: 1.2,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: AppSpace.md),
        // Shortcut Search Destinasi
        GestureDetector(
          onTap: () => widget.onNavigateTab(1),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: palette.border),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.search,
                  size: 18,
                  color: palette.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Cari destinasi, kategori, atau harga tiket...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(color: palette.textSecondary, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        // Shortcut Fitur Utama (Top-Up, Peta, Cuaca, Laporan)
        Container(
          padding: const EdgeInsets.all(AppSpace.md),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SALDO TRAVELMATE',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppFormatters.currency(user?.balance ?? 0),
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              CupertinoButton(
                color: palette.accent,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onPressed: () {
                  Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) => const WalletTopUpScreen(),
                    ),
                  );
                },
                child: Text(
                  '+ Top-Up',
                  style: TextStyle(
                    color: palette.onAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Row(
          children: [
            _QuickShortcut(
              palette: palette,
              icon: CupertinoIcons.equal_square_fill,
              label: 'Simulasi Biaya',
              onTap: () {
                Navigator.of(context).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => const TripSimulatorScreen(),
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            _QuickShortcut(
              palette: palette,
              icon: CupertinoIcons.map_fill,
              label: 'Peta & Rute',
              onTap: () {
                Navigator.of(context).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => const MapsRouteScreen(),
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            _QuickShortcut(
              palette: palette,
              icon: CupertinoIcons.cloud_sun_fill,
              label: 'Cuaca',
              onTap: () {
                Navigator.of(context).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => const WeatherScreen(),
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            _QuickShortcut(
              palette: palette,
              icon: CupertinoIcons.chart_pie_fill,
              label: 'Laporan',
              onTap: () => widget.onNavigateTab(3),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        // Kartu Perjalanan Aktif & Ringkasan Anggaran
        GestureDetector(
          onTap: () {
            if (activeTrip != null) {
              Navigator.of(context).push(
                CupertinoPageRoute<void>(
                  builder: (_) => TripDetailScreen(trip: activeTrip),
                ),
              );
            } else {
              widget.onNavigateTab(2);
            }
          },
          child: Container(
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: palette.accent,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: activeTrip == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BELUM ADA PERJALANAN AKTIF',
                        style: TextStyle(
                          color: palette.onAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Buat perjalanan baru di tab Trip untuk mulai menghitung anggaran dan jadwal.',
                        style: TextStyle(
                          color: palette.onAccent,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'PERJALANAN AKTIF',
                            style: TextStyle(
                              color: palette.onAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const Spacer(),
                          StatusBadge.budgetHealth(
                            tripProvider.budgetHealthStatus,
                            palette,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        activeTrip.tripName,
                        style: TextStyle(
                          color: palette.onAccent,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${AppFormatters.dateRange(activeTrip.startDate, activeTrip.endDate)} • ${activeTrip.participantCount} peserta',
                        style: TextStyle(color: palette.onAccent, fontSize: 13),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Anggaran: ${AppFormatters.currency(activeTrip.budget)}  |  Sisa: ${AppFormatters.currency(tripProvider.remainingBudget)}',
                        style: TextStyle(
                          color: palette.onAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        // Ringkasan Cuaca Open-Meteo
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              CupertinoPageRoute<void>(builder: (_) => const WeatherScreen()),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: palette.border),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.cloud_sun_fill,
                  size: 28,
                  color: palette.accent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _weatherLoading
                      ? Text(
                          'Memuat prakiraan cuaca...',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 13,
                          ),
                        )
                      : _weather != null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_weather!.locationLabel ?? 'Lokasi'} • ${_weather!.temperatureC.toStringAsFixed(1)}°C',
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${_weather!.conditionLabel} • Angin ${_weather!.windSpeedKmh.toStringAsFixed(0)} km/j',
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              'Ketuk untuk melihat prakiraan cuaca lengkap',
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                ),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 16,
                  color: palette.textSecondary,
                ),
              ],
            ),
          ),
        ),
        if (cheapest != null) ...[
          const SizedBox(height: AppSpace.lg),
          Text(
            'Rekomendasi Paling Hemat',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            children: [
              GlassListTile(
                leading: Icon(CupertinoIcons.tag_fill, color: palette.accent),
                title: Text(
                  cheapest.name,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${cheapest.address} • ★ ${cheapest.rating.toStringAsFixed(1)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: palette.textSecondary, fontSize: 12),
                ),
                trailing: Text(
                  cheapest.ticketPrice == 0
                      ? 'Gratis'
                      : AppFormatters.currency(cheapest.ticketPrice),
                  style: TextStyle(
                    color: palette.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) =>
                          DestinationDetailScreen(destination: cheapest),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
        if (destProvider.categories.isNotEmpty) ...[
          const SizedBox(height: AppSpace.lg),
          Text(
            'Kategori Wisata',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final cat in destProvider.categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GlassToggle.button(
                      value: false,
                      surfaceStyle: GlassSurfaceStyle.solid,
                      label: cat.name,
                      onChanged: (_) {
                        destProvider.setCategoryFilter(cat.id);
                        widget.onNavigateTab(1);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (popular.isNotEmpty) ...[
          const SizedBox(height: AppSpace.lg),
          Text(
            'Destinasi Populer',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            children: [
              for (final dest in popular)
                GlassListTile(
                  title: Text(
                    dest.name,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '★ ${dest.rating.toStringAsFixed(1)} • ${dest.address}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: palette.textSecondary, fontSize: 12),
                  ),
                  trailing: Text(
                    dest.ticketPrice == 0
                        ? 'Gratis'
                        : AppFormatters.compactCurrency(dest.ticketPrice),
                    style: TextStyle(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (_) =>
                            DestinationDetailScreen(destination: dest),
                      ),
                    );
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _QuickShortcut extends StatelessWidget {
  const _QuickShortcut({
    required this.palette,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final AppPalette palette;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: palette.accent),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
