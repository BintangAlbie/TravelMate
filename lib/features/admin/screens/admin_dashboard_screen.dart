import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../theme/app_theme.dart';
import '../../explore/providers/destination_provider.dart';
import '../providers/admin_provider.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context).asAdmin();
    final admin = context.watch<AdminProvider>();
    final destProvider = context.watch<DestinationProvider>();

    final totalUsers = admin.users.length;
    final totalDestinations = destProvider.allDestinations.length;
    final totalTrips = admin.trips.length;
    final totalCategories = destProvider.categories.length;
    final popular = destProvider.popularDestinations;

    // Distribusi status perjalanan untuk BarChart Admin
    final statusCounts = <TripStatus, int>{
      for (final s in TripStatus.values)
        s: admin.trips.where((t) => t.status == s).length,
    };
    final maxCount = statusCounts.values.fold<int>(
      1,
      (prev, val) => val > prev ? val : prev,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120,
      ),
      children: [
        Text(
          'PANEL ADMINISTRATOR',
          style: TextStyle(
            color: palette.accent,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Ringkasan Operasional TravelMate',
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        if (admin.pendingTopUpCount > 0 ||
            admin.pendingMitraCount > 0 ||
            admin.pendingWithdrawCount > 0) ...[
          const SizedBox(height: AppSpace.sm),
          Container(
            padding: const EdgeInsets.all(AppSpace.sm),
            decoration: BoxDecoration(
              color: palette.warningSurface,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  CupertinoIcons.bell_fill,
                  size: 18,
                  color: palette.onWarningSurface,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Antrean Verifikasi Admin (Tab Komunitas):\n'
                    '• Top-Up Saldo User: ${admin.pendingTopUpCount} menunggu ACC\n'
                    '• Akun Mitra Wisata: ${admin.pendingMitraCount} menunggu ACC\n'
                    '• Pencairan Saldo Mitra: ${admin.pendingWithdrawCount} menunggu ACC',
                    style: TextStyle(
                      color: palette.onWarningSurface,
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpace.md),
        // 4 Statistik Utama (2x2 Grid Responsif)
        Row(
          children: [
            Expanded(
              child: _StatCard(
                palette: palette,
                label: 'Pengguna',
                value: '$totalUsers',
                icon: CupertinoIcons.person_2_fill,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: _StatCard(
                palette: palette,
                label: 'Destinasi',
                value: '$totalDestinations',
                icon: CupertinoIcons.map_pin_ellipse,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                palette: palette,
                label: 'Perjalanan',
                value: '$totalTrips',
                icon: CupertinoIcons.briefcase_fill,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: _StatCard(
                palette: palette,
                label: 'Kategori',
                value: '$totalCategories',
                icon: CupertinoIcons.square_grid_2x2_fill,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        // Grafik Statistik Status Perjalanan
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
                'Statistik Status Perjalanan',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpace.md),
              SizedBox(
                height: 180,
                child: BarChart(
                  BarChartData(
                    maxY: (maxCount + 1).toDouble(),
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (val, _) {
                            const labels = [
                              'Draft',
                              'Renc',
                              'Jalan',
                              'Slsi',
                              'Batal',
                            ];
                            final i = val.toInt();
                            if (i < 0 || i >= labels.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                labels[i],
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < TripStatus.values.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: (statusCounts[TripStatus.values[i]] ?? 0)
                                  .toDouble(),
                              color: palette.accent,
                              width: 18,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'DESTINASI POPULER',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: popular.isEmpty
              ? [
                  GlassListTile(
                    title: Text(
                      'Belum ada destinasi terdaftar.',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ),
                ]
              : [
                  for (final d in popular)
                    GlassListTile(
                      title: Text(
                        d.name,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${d.status.label} • ★ ${d.rating.toStringAsFixed(1)}',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: Text(
                        AppFormatters.compactCurrency(d.ticketPrice),
                        style: TextStyle(
                          color: palette.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
        ),
        const SizedBox(height: AppSpace.md),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'RINGKASAN PENGGUNA (${admin.users.where((u) => u.isUser).length} Wisatawan • '
            '${admin.users.where((u) => u.isMitra).length} Mitra • '
            '${admin.users.where((u) => u.isAdmin).length} Admin)',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: admin.users.isEmpty
              ? [
                  GlassListTile(
                    title: Text(
                      'Belum ada pengguna terdaftar.',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ),
                ]
              : [
                  for (final u in admin.users.take(5))
                    GlassListTile(
                      title: Text(
                        u.name.isEmpty ? u.email : u.name,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${u.email} • Saldo ${AppFormatters.compactCurrency(u.balance)}',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: Text(
                        u.role.toUpperCase(),
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
        ),
        const SizedBox(height: AppSpace.md),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'AKTIVITAS PERJALANAN TERBARU',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: admin.trips.isEmpty
              ? [
                  GlassListTile(
                    title: Text(
                      'Belum ada perjalanan dari pengguna.',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ),
                ]
              : [
                  for (final t in admin.trips.take(5))
                    GlassListTile(
                      title: Text(
                        t.tripName,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${AppFormatters.dateRange(t.startDate, t.endDate)} • ${t.status.label}',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: Text(
                        AppFormatters.compactCurrency(t.budget),
                        style: TextStyle(
                          color: palette.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.palette,
    required this.label,
    required this.value,
    required this.icon,
  });

  final AppPalette palette;
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: palette.accent),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: palette.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
