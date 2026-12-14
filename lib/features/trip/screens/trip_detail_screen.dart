import 'package:flutter/cupertino.dart';
import 'package:latlong2/latlong.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/sc3_calculator.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/budget_model.dart';
import '../../../data/models/destination_model.dart';
import '../../../data/models/expense_model.dart';
import '../../../data/models/trip_model.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../explore/providers/destination_provider.dart';
import '../../maps/screens/maps_route_screen.dart';
import '../../wallet/screens/wallet_topup_screen.dart';
import '../providers/trip_provider.dart';

class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({super.key, required this.trip});

  final TripModel trip;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  int _sectionIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TripProvider>().selectTrip(widget.trip.id);
    });
  }

  void _openTripRouteMap(
    TripProvider tripProvider,
    DestinationProvider destProvider,
  ) {
    final waypoints = <MapWaypoint>[];
    for (final item in tripProvider.itinerary) {
      final dest = destProvider.findById(item.destinationId);
      if (dest != null) {
        waypoints.add(
          MapWaypoint(
            label: '${item.visitOrder}. ${dest.name}',
            point: LatLng(dest.latitude, dest.longitude),
          ),
        );
      }
    }
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => MapsRouteScreen(initialWaypoints: waypoints),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final tripProvider = context.watch<TripProvider>();
    final destProvider = context.watch<DestinationProvider>();
    final trip = tripProvider.selectedTrip ?? widget.trip;

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: Text(
          trip.tripName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: palette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          GlassIconButton(
            icon: Icon(CupertinoIcons.map, color: palette.textPrimary),
            onPressed: () => _openTripRouteMap(tripProvider, destProvider),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.md,
              AppSpace.sm,
              AppSpace.md,
              AppSpace.xs,
            ),
            child: GlassSegmentedControl(
              segments: const [
                GlassSegment(label: 'Itinerary'),
                GlassSegment(label: 'Budget'),
                GlassSegment(label: 'Pengeluaran'),
              ],
              selectedIndex: _sectionIndex,
              onSegmentSelected: (i) => setState(() => _sectionIndex = i),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _sectionIndex,
              children: [
                _ItinerarySection(
                  trip: trip,
                  onOpenMap: () => _openTripRouteMap(tripProvider, destProvider),
                ),
                _BudgetSection(trip: trip),
                _ExpenseSection(trip: trip),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ItinerarySection extends StatelessWidget {
  const _ItinerarySection({required this.trip, required this.onOpenMap});

  final TripModel trip;
  final VoidCallback onOpenMap;

  void _openAddItinerarySheet(BuildContext context) {
    final destProvider = context.read<DestinationProvider>();
    final tripProvider = context.read<TripProvider>();
    final destinations = destProvider.allDestinations;
    if (destinations.isEmpty) {
      GlassToast.show(
        context,
        message: 'Belum ada destinasi di katalog untuk ditambahkan.',
        type: GlassToastType.info,
      );
      return;
    }

    var selectedDest = destinations.first;
    var visitDate = trip.startDate;
    final startCtrl = TextEditingController(text: '09:00');
    final endCtrl = TextEditingController(text: '11:00');
    final durationCtrl = TextEditingController(text: '120');
    final notesCtrl = TextEditingController();

    showAppModalSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx);
        return StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppModalHeader(title: 'Tambah Jadwal Kunjungan'),
                const SizedBox(height: AppSpace.sm),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final d in destinations)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GlassToggle.button(
                            value: selectedDest.id == d.id,
                            surfaceStyle: GlassSurfaceStyle.solid,
                            label: d.name,
                            activeColor: palette.accent,
                            onChanged: (_) =>
                                setModalState(() => selectedDest = d),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                CupertinoButton(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  onPressed: () async {
                    dismissKeyboard();
                    final picked = await showGlassDatePicker(
                      context: sheetCtx,
                      initialDateTime: visitDate,
                      mode: GlassDatePickerMode.date,
                    );
                    if (picked != null) {
                      setModalState(() => visitDate = picked);
                    }
                  },
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.calendar,
                        size: 16,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tanggal Kunjungan: ${AppFormatters.date(visitDate)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Row(
                  children: [
                    Expanded(
                      child: GlassTextField(
                        controller: startCtrl,
                        placeholder: 'Jam mulai (09:00)',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlassTextField(
                        controller: endCtrl,
                        placeholder: 'Jam selesai (11:00)',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                GlassTextField(
                  controller: durationCtrl,
                  placeholder: 'Durasi (menit)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpace.sm),
                GlassTextField(
                  controller: notesCtrl,
                  placeholder: 'Catatan kunjungan (opsional)',
                ),
                const SizedBox(height: AppSpace.md),
                SizedBox(
                  width: double.infinity,
                  child: CupertinoButton(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    onPressed: () async {
                      final dur = int.tryParse(durationCtrl.text.trim()) ?? 120;
                      try {
                        await tripProvider.addItineraryItem(
                          tripId: trip.id,
                          destinationId: selectedDest.id,
                          visitDate: visitDate,
                          startTime: startCtrl.text.trim().isEmpty
                              ? '09:00'
                              : startCtrl.text.trim(),
                          endTime: endCtrl.text.trim().isEmpty
                              ? '11:00'
                              : endCtrl.text.trim(),
                          durationMinutes: dur <= 0 ? 60 : dur,
                          notes: notesCtrl.text,
                        );
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                      } on AppException catch (e) {
                        if (!sheetCtx.mounted) return;
                        GlassToast.show(
                          sheetCtx,
                          message: e.message,
                          type: GlassToastType.error,
                        );
                      }
                    },
                    child: Text(
                      'Simpan ke Itinerary',
                      style: TextStyle(
                        color: palette.onAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final tripProvider = context.watch<TripProvider>();
    final destProvider = context.watch<DestinationProvider>();
    final items = tripProvider.itinerary;

    return ListView(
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
              child: CupertinoButton(
                color: palette.accent,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding: const EdgeInsets.symmetric(vertical: 11),
                onPressed: () => _openAddItinerarySheet(context),
                child: Text(
                  '+ Tambah Destinasi',
                  style: TextStyle(
                    color: palette.onAccent,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (items.length >= 2) ...[
              const SizedBox(width: 8),
              CupertinoButton(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                onPressed: () async {
                  final mapById = <String, DestinationModel>{
                    for (final d in destProvider.allDestinations) d.id: d,
                  };
                  final firstDest = mapById[items.first.destinationId];
                  if (firstDest == null) return;
                  await tripProvider.optimizeItineraryNearestNeighbor(
                    tripId: trip.id,
                    startLat: firstDest.latitude,
                    startLon: firstDest.longitude,
                    destinationById: mapById,
                  );
                  if (!context.mounted) return;
                  GlassToast.show(
                    context,
                    message:
                        'Urutan kunjungan berhasil dioptimalkan berdasarkan rute terdekat.',
                    type: GlassToastType.success,
                  );
                },
                child: Text(
                  'Optimalkan Rute',
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpace.md),
        if (items.isEmpty)
          EmptyStateView(
            icon: CupertinoIcons.calendar_today,
            title: 'Itinerary Masih Kosong',
            message:
                'Tambahkan destinasi wisata untuk menyusun jadwal jam, durasi, dan rute kunjungan.',
            actionLabel: 'Tambah Destinasi',
            onAction: () => _openAddItinerarySheet(context),
          )
        else ...[
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'JADWAL KUNJUNGAN (${items.length} TITIK)',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: [
              for (var i = 0; i < items.length; i++) ...[
                Builder(
                  builder: (_) {
                    final item = items[i];
                    final dest = destProvider.findById(item.destinationId);
                    return GlassListTile(
                      leading: Text(
                        '#${item.visitOrder}',
                        style: TextStyle(
                          color: palette.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      title: Text(
                        dest?.name ?? 'Destinasi (${item.destinationId})',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${AppFormatters.date(item.visitDate)} • ${item.startTime}-${item.endTime} '
                        '(${AppFormatters.durationFromMinutes(item.durationMinutes)})'
                        '${item.notes.isNotEmpty ? '\n${item.notes}' : ''}',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (i > 0)
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(28, 28),
                              onPressed: () =>
                                  tripProvider.reorderItinerary(trip.id, i, i - 1),
                              child: Icon(
                                CupertinoIcons.arrow_up,
                                size: 17,
                                color: palette.textSecondary,
                              ),
                            ),
                          if (i < items.length - 1)
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(28, 28),
                              onPressed: () =>
                                  tripProvider.reorderItinerary(trip.id, i, i + 2),
                              child: Icon(
                                CupertinoIcons.arrow_down,
                                size: 17,
                                color: palette.textSecondary,
                              ),
                            ),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(28, 28),
                            onPressed: () => tripProvider.deleteItineraryItem(
                              trip.id,
                              item.id,
                            ),
                            child: Icon(
                              CupertinoIcons.trash,
                              size: 17,
                              color: palette.danger,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.md),
          CupertinoButton(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.control),
            padding: const EdgeInsets.symmetric(vertical: 12),
            onPressed: onOpenMap,
            child: Text(
              'Lihat Rute Seluruh Itinerary di Peta',
              style: TextStyle(
                color: palette.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _BudgetSection extends StatelessWidget {
  const _BudgetSection({required this.trip});

  final TripModel trip;

  void _openAddBudgetSheet(BuildContext context, {BudgetModel? editing}) {
    final tripProvider = context.read<TripProvider>();
    var selectedCategory = editing?.category ?? BudgetCategory.transportasi;
    final amountCtrl = TextEditingController(
      text: editing != null ? editing.estimatedAmount.toStringAsFixed(0) : '',
    );
    final descCtrl = TextEditingController(text: editing?.description ?? '');

    showAppModalSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx);
        return StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppModalHeader(
                title: editing == null
                    ? 'Tambah Pos Anggaran'
                    : 'Edit Pos Anggaran',
              ),
                const SizedBox(height: AppSpace.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final cat in BudgetCategory.values)
                      GlassToggle.button(
                        value: selectedCategory == cat,
                        surfaceStyle: GlassSurfaceStyle.solid,
                        label: cat.label,
                        activeColor: palette.accent,
                        onChanged: (_) =>
                            setModalState(() => selectedCategory = cat),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                GlassTextField(
                  controller: amountCtrl,
                  placeholder: 'Estimasi nominal (Rp)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpace.sm),
                GlassTextField(
                  controller: descCtrl,
                  placeholder: 'Keterangan (mis. BBM, Hotel 2 malam)',
                ),
                const SizedBox(height: AppSpace.md),
                SizedBox(
                  width: double.infinity,
                  child: CupertinoButton(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    onPressed: () async {
                      final err = AppValidators.nonNegativeNumber(
                        amountCtrl.text,
                        'Nominal',
                      );
                      if (err != null) {
                        GlassToast.show(
                          sheetCtx,
                          message: err,
                          type: GlassToastType.warning,
                        );
                        return;
                      }
                      final nominal = double.parse(amountCtrl.text.trim());
                      try {
                        if (editing == null) {
                          await tripProvider.createBudget(
                            tripId: trip.id,
                            category: selectedCategory,
                            estimatedAmount: nominal,
                            description: descCtrl.text,
                          );
                        } else {
                          await tripProvider.updateBudget(
                            budgetId: editing.id,
                            category: selectedCategory,
                            estimatedAmount: nominal,
                            description: descCtrl.text,
                          );
                        }
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                      } on AppException catch (e) {
                        if (!sheetCtx.mounted) return;
                        GlassToast.show(
                          sheetCtx,
                          message: e.message,
                          type: GlassToastType.error,
                        );
                      }
                    },
                    child: Text(
                      'Simpan Anggaran',
                      style: TextStyle(
                        color: palette.onAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        );
      },
    );
  }

  void _openSc3CalculatorSheet(BuildContext context) {
    final tripProvider = context.read<TripProvider>();
    final distCtrl = TextEditingController(text: '120');
    final rateCtrl = TextEditingController(text: '3500');
    final extraCtrl = TextEditingController(text: '50000');
    final priceNightCtrl = TextEditingController(text: '450000');
    final nightsCtrl = TextEditingController(
      text: Sc3Calculator.calculateTripDurationDays(
        startDate: trip.startDate,
        endDate: trip.endDate,
      ).toString(),
    );
    final roomsCtrl = TextEditingController(text: '1');
    final ticketCtrl = TextEditingController(text: '50000');
    final visitorsCtrl = TextEditingController(text: '${trip.participantCount}');

    showAppModalSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final trans = Sc3Calculator.calculateTransportCost(
              distanceKm: double.tryParse(distCtrl.text) ?? 0,
              ratePerKm: double.tryParse(rateCtrl.text) ?? 0,
              extraCost: double.tryParse(extraCtrl.text) ?? 0,
            );
            final acc = Sc3Calculator.calculateAccommodationCost(
              pricePerNight: double.tryParse(priceNightCtrl.text) ?? 0,
              nights: int.tryParse(nightsCtrl.text) ?? 0,
              rooms: int.tryParse(roomsCtrl.text) ?? 0,
            );
            final tick = Sc3Calculator.calculateTicketCost(
              ticketPrice: double.tryParse(ticketCtrl.text) ?? 0,
              visitorCount: int.tryParse(visitorsCtrl.text) ?? 0,
            );

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppModalHeader(title: 'Kalkulator Estimasi Biaya'),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    'Transportasi: ${AppFormatters.currency(trans)}',
                    style: TextStyle(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: GlassTextField(
                          controller: distCtrl,
                          placeholder: 'Jarak km',
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: GlassTextField(
                          controller: rateCtrl,
                          placeholder: 'Tarif/km',
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: GlassTextField(
                          controller: extraCtrl,
                          placeholder: 'Tambahan',
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    'Penginapan: ${AppFormatters.currency(acc)}',
                    style: TextStyle(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: GlassTextField(
                          controller: priceNightCtrl,
                          placeholder: 'Harga/malam',
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: GlassTextField(
                          controller: nightsCtrl,
                          placeholder: 'Malam',
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: GlassTextField(
                          controller: roomsCtrl,
                          placeholder: 'Kamar',
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    'Tiket Wisata: ${AppFormatters.currency(tick)}',
                    style: TextStyle(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: GlassTextField(
                          controller: ticketCtrl,
                          placeholder: 'Harga tiket',
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: GlassTextField(
                          controller: visitorsCtrl,
                          placeholder: 'Pengunjung',
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.md),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      onPressed: () async {
                        if (trans > 0) {
                          await tripProvider.createBudget(
                            tripId: trip.id,
                            category: BudgetCategory.transportasi,
                            estimatedAmount: trans,
                            description: 'Estimasi Transportasi',
                          );
                        }
                        if (acc > 0) {
                          await tripProvider.createBudget(
                            tripId: trip.id,
                            category: BudgetCategory.penginapan,
                            estimatedAmount: acc,
                            description: 'Estimasi Penginapan',
                          );
                        }
                        if (tick > 0) {
                          await tripProvider.createBudget(
                            tripId: trip.id,
                            category: BudgetCategory.tiketWisata,
                            estimatedAmount: tick,
                            description: 'Estimasi Tiket Wisata',
                          );
                        }
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        GlassToast.show(
                          context,
                          message:
                              'Hasil estimasi berhasil disimpan ke Budget Planner.',
                          type: GlassToastType.success,
                        );
                      },
                      child: Text(
                        'Simpan 3 Hasil ke Budget Planner',
                        style: TextStyle(
                          color: palette.onAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final tp = context.watch<TripProvider>();
    final usagePct = tp.budgetUsagePercentage;
    final status = tp.budgetHealthStatus;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        AppSpace.xl,
      ),
      children: [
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
                      'Ringkasan Anggaran',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  StatusBadge.budgetHealth(status, palette),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              _MetricLine(
                palette: palette,
                label: 'Total Anggaran Trip',
                value: AppFormatters.currency(trip.budget),
              ),
              _MetricLine(
                palette: palette,
                label: 'Total Estimasi (6 Kategori)',
                value: AppFormatters.currency(tp.totalEstimatedCost),
              ),
              _MetricLine(
                palette: palette,
                label: 'Pengeluaran Aktual',
                value: AppFormatters.currency(tp.totalActualExpense),
              ),
              _MetricLine(
                palette: palette,
                label: 'Sisa Anggaran',
                value: AppFormatters.currency(tp.remainingBudget),
                highlightDanger: tp.remainingBudget < 0,
              ),
              _MetricLine(
                palette: palette,
                label: 'Biaya per Orang (${trip.participantCount} org)',
                value: AppFormatters.currency(tp.costPerPerson),
              ),
              _MetricLine(
                palette: palette,
                label: 'Persentase Terpakai',
                value: AppFormatters.percentage(usagePct),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  child: Stack(
                    children: [
                      Container(color: palette.surfaceMuted),
                      FractionallySizedBox(
                        widthFactor: (usagePct / 100).clamp(0.0, 1.0),
                        child: Container(
                          color: status == BudgetHealthStatus.overBudget
                              ? palette.danger
                              : (status == BudgetHealthStatus.nearLimit
                                  ? palette.warning
                                  : palette.accent),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(8),
                  onPressed: () {
                    final ctrl = TextEditingController(
                      text: trip.budget.toStringAsFixed(0),
                    );
                    showAppModalSheet<void>(
                      context: context,
                      builder: (sCtx) {
                        final p = AppPalette.ofContext(sCtx);
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppModalHeader(
                              title: 'Atur Total Anggaran Trip',
                            ),
                            const SizedBox(height: AppSpace.sm),
                            GlassTextField(
                              controller: ctrl,
                              placeholder: 'Total anggaran (Rp)',
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: AppSpace.md),
                            SizedBox(
                              width: double.infinity,
                              child: CupertinoButton(
                                color: p.accent,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.control),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                onPressed: () async {
                                  dismissKeyboard();
                                  final err = AppValidators.nonNegativeNumber(
                                    ctrl.text,
                                    'Total anggaran',
                                  );
                                  if (err != null) {
                                    GlassToast.show(
                                      sCtx,
                                      message: err,
                                      type: GlassToastType.warning,
                                    );
                                    return;
                                  }
                                  await tp.updateTrip(
                                    tripId: trip.id,
                                    tripName: trip.tripName,
                                    startDate: trip.startDate,
                                    endDate: trip.endDate,
                                    participantCount: trip.participantCount,
                                    budget: double.parse(ctrl.text.trim()),
                                    status: trip.status,
                                    notes: trip.notes,
                                  );
                                  if (!sCtx.mounted) return;
                                  Navigator.of(sCtx).pop();
                                },
                                child: Text(
                                  'Simpan Total Anggaran',
                                  style: TextStyle(
                                    color: p.onAccent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                  child: Text(
                    'Atur Total Anggaran',
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Row(
          children: [
            Expanded(
              child: CupertinoButton(
                color: palette.accent,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding: const EdgeInsets.symmetric(vertical: 11),
                onPressed: () => _openAddBudgetSheet(context),
                child: Text(
                  '+ Pos Budget',
                  style: TextStyle(
                    color: palette.onAccent,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CupertinoButton(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding: const EdgeInsets.symmetric(vertical: 11),
                onPressed: () => _openSc3CalculatorSheet(context),
                child: Text(
                  'Kalkulator Biaya',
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
        const SizedBox(height: AppSpace.md),
        if (tp.budgets.isEmpty)
          EmptyStateView(
            icon: CupertinoIcons.money_dollar_circle,
            title: 'Belum Ada Pos Budget',
            message:
                'Tambahkan pos estimasi atau gunakan Kalkulator Biaya untuk menghitung transportasi, penginapan, dan tiket.',
            actionLabel: 'Buka Kalkulator Biaya',
            onAction: () => _openSc3CalculatorSheet(context),
          )
        else
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'POS ANGGARAN (${tp.budgets.length})',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: [
              for (final b in tp.budgets)
                GlassListTile(
                  title: Text(
                    b.category.label,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${b.description.isEmpty ? 'Tanpa keterangan' : b.description}\n'
                    'Estimasi: ${AppFormatters.currency(b.estimatedAmount)} • Aktual: ${AppFormatters.currency(b.actualAmount)}',
                    style: TextStyle(color: palette.textSecondary, fontSize: 12),
                  ),
                  onTap: () => _openAddBudgetSheet(context, editing: b),
                  trailing: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => tp.deleteBudget(b.id),
                    child: Icon(
                      CupertinoIcons.trash,
                      size: 18,
                      color: palette.danger,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _ExpenseSection extends StatelessWidget {
  const _ExpenseSection({required this.trip});

  final TripModel trip;

  void _openExpenseSheet(BuildContext context, {ExpenseModel? editing}) {
    final tp = context.read<TripProvider>();
    final currentBalance =
        context.read<AuthProvider>().currentUser?.balance ?? 0;
    var selectedCategory = editing?.category ?? BudgetCategory.makanan;
    var expenseDate = editing?.expenseDate ?? DateTime.now();
    var payFromBalance = editing == null;
    final descCtrl = TextEditingController(text: editing?.description ?? '');
    final amountCtrl = TextEditingController(
      text: editing != null ? editing.amount.toStringAsFixed(0) : '',
    );

    showAppModalSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final parsedAmount = double.tryParse(amountCtrl.text.trim()) ?? 0;
            final insufficientBalance =
                editing == null && payFromBalance && parsedAmount > currentBalance;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppModalHeader(
                  title: editing == null
                      ? 'Catat Pengeluaran'
                      : 'Edit Pengeluaran',
                ),
                  const SizedBox(height: AppSpace.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final cat in BudgetCategory.values)
                        GlassToggle.button(
                          value: selectedCategory == cat,
                          surfaceStyle: GlassSurfaceStyle.solid,
                          label: cat.label,
                          activeColor: palette.accent,
                          onChanged: (_) =>
                              setModalState(() => selectedCategory = cat),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),
                  GlassTextField(
                    controller: descCtrl,
                    placeholder: 'Deskripsi pengeluaran',
                  ),
                  const SizedBox(height: AppSpace.sm),
                  GlassTextField(
                    controller: amountCtrl,
                    placeholder: 'Nominal (Rp)',
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  CupertinoButton(
                    color: palette.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    onPressed: () async {
                      dismissKeyboard();
                      final picked = await showGlassDatePicker(
                        context: sheetCtx,
                        initialDateTime: expenseDate,
                        mode: GlassDatePickerMode.date,
                      );
                      if (picked != null) {
                        setModalState(() => expenseDate = picked);
                      }
                    },
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.calendar,
                          size: 16,
                          color: palette.accent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tanggal: ${AppFormatters.date(expenseDate)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (editing == null) ...[
                    const SizedBox(height: AppSpace.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bayar dari Saldo TravelMate',
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Saldo tersedia: ${AppFormatters.currency(currentBalance)}',
                                  style: TextStyle(
                                    color: insufficientBalance
                                        ? palette.danger
                                        : palette.textSecondary,
                                    fontSize: 12,
                                    fontWeight: insufficientBalance
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GlassSwitch(
                            value: payFromBalance,
                            onChanged: (val) =>
                                setModalState(() => payFromBalance = val),
                            activeColor: palette.accent,
                          ),
                        ],
                      ),
                    ),
                    if (insufficientBalance) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Saldo tidak mencukupi untuk nominal ini.',
                              style: TextStyle(
                                color: palette.danger,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: const Size(28, 28),
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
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
                    ],
                  ],
                  const SizedBox(height: AppSpace.md),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      onPressed: () async {
                        final descErr = AppValidators.requiredText(
                          descCtrl.text,
                          'Deskripsi',
                        );
                        final amtErr = AppValidators.positiveNumber(
                          amountCtrl.text,
                          'Nominal',
                        );
                        if (descErr != null || amtErr != null) {
                          GlassToast.show(
                            sheetCtx,
                            message: descErr ?? amtErr!,
                            type: GlassToastType.warning,
                          );
                          return;
                        }
                        final nominal = double.parse(amountCtrl.text.trim());
                        if (editing == null &&
                            payFromBalance &&
                            nominal > currentBalance) {
                          GlassToast.show(
                            sheetCtx,
                            message:
                                'Saldo TravelMate tidak mencukupi. Silakan top-up saldo terlebih dahulu.',
                            type: GlassToastType.error,
                          );
                          return;
                        }
                        String? matchingBudgetId;
                        for (final b in tp.budgets) {
                          if (b.category == selectedCategory) {
                            matchingBudgetId = b.id;
                            break;
                          }
                        }
                        try {
                          if (editing == null) {
                            await tp.createExpense(
                              tripId: trip.id,
                              category: selectedCategory,
                              description: descCtrl.text,
                              amount: nominal,
                              expenseDate: expenseDate,
                              budgetId: matchingBudgetId,
                              payFromBalance: payFromBalance,
                            );
                          } else {
                            await tp.updateExpense(
                              previous: editing,
                              category: selectedCategory,
                              description: descCtrl.text,
                              amount: nominal,
                              expenseDate: expenseDate,
                            );
                          }
                          if (!sheetCtx.mounted) return;
                          Navigator.of(sheetCtx).pop();
                        } on AppException catch (e) {
                          if (!sheetCtx.mounted) return;
                          GlassToast.show(
                            sheetCtx,
                            message: e.message,
                            type: GlassToastType.error,
                          );
                        }
                      },
                      child: Text(
                        'Simpan Pengeluaran',
                        style: TextStyle(
                          color: palette.onAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final tp = context.watch<TripProvider>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        AppSpace.xl,
      ),
      children: [
        CupertinoButton(
          color: palette.accent,
          borderRadius: BorderRadius.circular(AppRadius.control),
          padding: const EdgeInsets.symmetric(vertical: 12),
          onPressed: () => _openExpenseSheet(context),
          child: Text(
            '+ Catat Pengeluaran Aktual',
            style: TextStyle(
              color: palette.onAccent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          'Total aktual: ${AppFormatters.currency(tp.totalActualExpense)}  •  Rata-rata: ${AppFormatters.currency(tp.averageExpensePerTransaction)}/transaksi',
          style: TextStyle(color: palette.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: AppSpace.md),
        if (tp.expenses.isEmpty)
          EmptyStateView(
            icon: CupertinoIcons.doc_text,
            title: 'Belum Ada Pengeluaran',
            message:
                'Setiap pengeluaran yang dicatat otomatis memperbarui sisa anggaran dan status peringatan.',
            actionLabel: 'Catat Sekarang',
            onAction: () => _openExpenseSheet(context),
          )
        else
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'RIWAYAT PENGELUARAN (${tp.expenses.length})',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: [
              for (final e in tp.expenses)
                GlassListTile(
                  title: Text(
                    e.description,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${e.category.label} • ${AppFormatters.date(e.expenseDate)}',
                    style: TextStyle(color: palette.textSecondary, fontSize: 12),
                  ),
                  onTap: () => _openExpenseSheet(context, editing: e),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppFormatters.currency(e.amount),
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 6),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(28, 28),
                        onPressed: () => tp.deleteExpense(e),
                        child: Icon(
                          CupertinoIcons.trash,
                          size: 17,
                          color: palette.danger,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _MetricLine extends StatelessWidget {
  const _MetricLine({
    required this.palette,
    required this.label,
    required this.value,
    this.highlightDanger = false,
  });

  final AppPalette palette;
  final String label;
  final String value;
  final bool highlightDanger;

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
              color: highlightDanger ? palette.danger : palette.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
