import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/services/pdf_report_service.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../trip/providers/trip_provider.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _pdfService = PdfReportService();
  bool _exportingPdf = false;

  static const _chartColors = [
    Color(0xFF0F766E), // Deep Teal
    Color(0xFF14B8A6), // Bright Teal
    Color(0xFF334155), // Slate
    Color(0xFF64748B), // Muted Slate
    Color(0xFFD97706), // Warm Ochre
    Color(0xFFB91C1C), // Crimson
  ];

  Future<void> _exportPdf(TripProvider tp) async {
    final trip = tp.selectedTrip;
    if (trip == null) return;
    setState(() => _exportingPdf = true);
    try {
      await _pdfService.exportTripReport(
        trip: trip,
        budgets: tp.budgets,
        expenses: tp.expenses,
      );
    } catch (_) {
      if (!mounted) return;
      GlassToast.show(
        context,
        message: 'Gagal membuat dokumen PDF laporan.',
        type: GlassToastType.error,
      );
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final tp = context.watch<TripProvider>();
    final trip = tp.selectedTrip;

    if (tp.trips.isEmpty || trip == null) {
      return const EmptyStateView(
        icon: CupertinoIcons.chart_bar_alt_fill,
        title: 'Belum Ada Laporan Perjalanan',
        message:
            'Buat perjalanan dan catat anggaran atau pengeluaran di tab Trip untuk melihat grafik dan ekspor PDF.',
      );
    }

    final categories = BudgetCategory.values;
    final actualSections = <PieChartSectionData>[];
    for (var i = 0; i < categories.length; i++) {
      final amount = tp.actualByCategory(categories[i]);
      if (amount > 0) {
        actualSections.add(
          PieChartSectionData(
            value: amount,
            color: _chartColors[i % _chartColors.length],
            title: AppFormatters.compactCurrency(amount),
            radius: 56,
            titleStyle: const TextStyle(
              color: CupertinoColors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      }
    }

    final barGroups = <BarChartGroupData>[];
    double maxBarY = 100000;
    for (var i = 0; i < categories.length; i++) {
      final est = tp.estimatedByCategory(categories[i]);
      final act = tp.actualByCategory(categories[i]);
      if (est > maxBarY) maxBarY = est;
      if (act > maxBarY) maxBarY = act;
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: est,
              color: palette.textSecondary,
              width: 9,
              borderRadius: BorderRadius.circular(4),
            ),
            BarChartRodData(
              toY: act,
              color: palette.accent,
              width: 9,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120,
      ),
      children: [
        // Pemilih Trip
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final item in tp.trips)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GlassToggle.button(
                    value: trip.id == item.id,
                    surfaceStyle: GlassSurfaceStyle.solid,
                    label: item.tripName,
                    activeColor: palette.accent,
                    onChanged: (_) => tp.selectTrip(item.id),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        // Ringkasan Finansial SC3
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      trip.tripName,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  StatusBadge.budgetHealth(tp.budgetHealthStatus, palette),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              _ReportRow(
                palette: palette,
                label: 'Anggaran Total',
                value: AppFormatters.currency(trip.budget),
              ),
              _ReportRow(
                palette: palette,
                label: 'Estimasi Biaya',
                value: AppFormatters.currency(tp.totalEstimatedCost),
              ),
              _ReportRow(
                palette: palette,
                label: 'Pengeluaran Aktual',
                value: AppFormatters.currency(tp.totalActualExpense),
              ),
              _ReportRow(
                palette: palette,
                label: 'Sisa Anggaran',
                value: AppFormatters.currency(tp.remainingBudget),
              ),
              _ReportRow(
                palette: palette,
                label: 'Rata-rata Biaya / Orang',
                value: AppFormatters.currency(tp.costPerPerson),
              ),
              _ReportRow(
                palette: palette,
                label: 'Persentase Penghematan',
                value: AppFormatters.percentage(tp.savingsPercentage),
              ),
              const SizedBox(height: AppSpace.sm),
              SizedBox(
                width: double.infinity,
                child: CupertinoButton(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  onPressed: _exportingPdf ? null : () => _exportPdf(tp),
                  child: _exportingPdf
                      ? CupertinoActivityIndicator(color: palette.onAccent)
                      : Text(
                          'Ekspor Laporan PDF',
                          style: TextStyle(
                            color: palette.onAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        // Grafik 1: PieChart Pengeluaran per Kategori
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
                'Distribusi Pengeluaran per Kategori',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              if (actualSections.isEmpty)
                Text(
                  'Belum ada pengeluaran aktual untuk ditampilkan pada grafik.',
                  style: TextStyle(color: palette.textSecondary, fontSize: 13),
                )
              else ...[
                SizedBox(
                  height: 190,
                  child: PieChart(
                    PieChartData(
                      sections: actualSections,
                      centerSpaceRadius: 34,
                      sectionsSpace: 2,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < categories.length; i++)
                      if (tp.actualByCategory(categories[i]) > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: _chartColors[i % _chartColors.length],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              categories[i].label,
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        // Grafik 2: BarChart Estimasi vs Aktual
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
                'Perbandingan Estimasi vs Aktual',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Abu Slate = Estimasi • Teal = Pengeluaran Aktual',
                style: TextStyle(color: palette.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: AppSpace.md),
              SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    maxY: maxBarY * 1.15,
                    barGroups: barGroups,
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
                            const shortLabels = [
                              'Trans',
                              'Inap',
                              'Tiket',
                              'Makan',
                              'Blnj',
                              'Lain',
                            ];
                            final idx = val.toInt();
                            if (idx < 0 || idx >= shortLabels.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                shortLabels[idx],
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
            'RIWAYAT PERJALANAN (${tp.trips.length})',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: [
            for (final item in tp.trips)
              GlassListTile(
                title: Text(
                  item.tripName,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${AppFormatters.dateRange(item.startDate, item.endDate)} • ${item.status.label}',
                  style: TextStyle(color: palette.textSecondary, fontSize: 12),
                ),
                trailing: Text(
                  AppFormatters.compactCurrency(item.budget),
                  style: TextStyle(
                    color: palette.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () => tp.selectTrip(item.id),
              ),
          ],
        ),
      ],
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({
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
