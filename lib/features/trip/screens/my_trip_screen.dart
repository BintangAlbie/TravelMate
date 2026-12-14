import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/sc3_calculator.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/trip_model.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/floating_glass_pill.dart';
import '../providers/trip_provider.dart';
import 'trip_detail_screen.dart';

class MyTripScreen extends StatefulWidget {
  const MyTripScreen({super.key});

  @override
  State<MyTripScreen> createState() => _MyTripScreenState();
}

class _MyTripScreenState extends State<MyTripScreen> {
  TripStatus? _statusFilter;

  void _openTripFormSheet({TripModel? editing}) {
    final tp = context.read<TripProvider>();
    final nameCtrl = TextEditingController(text: editing?.tripName ?? '');
    final participantCtrl = TextEditingController(
      text: '${editing?.participantCount ?? 2}',
    );
    final budgetCtrl = TextEditingController(
      text: editing != null ? editing.budget.toStringAsFixed(0) : '2000000',
    );
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    var startDate = editing?.startDate ?? DateTime.now();
    var endDate =
        editing?.endDate ?? DateTime.now().add(const Duration(days: 2));
    var status = editing?.status ?? TripStatus.planned;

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
                    ? 'Buat Perjalanan Baru'
                    : 'Edit Perjalanan',
              ),
                const SizedBox(height: AppSpace.sm),
                GlassTextField(
                  controller: nameCtrl,
                  placeholder: 'Nama perjalanan (mis. Liburan Bandung)',
                ),
                const SizedBox(height: AppSpace.sm),
                Row(
                  children: [
                    Expanded(
                      child: GlassTextField(
                        controller: participantCtrl,
                        placeholder: 'Jumlah peserta',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlassTextField(
                        controller: budgetCtrl,
                        placeholder: 'Anggaran (Rp)',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                Row(
                  children: [
                    Expanded(
                      child: CupertinoButton(
                        color: palette.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        onPressed: () async {
                          dismissKeyboard();
                          final picked = await showGlassDatePicker(
                            context: sheetCtx,
                            initialDateTime: startDate,
                            mode: GlassDatePickerMode.date,
                          );
                          if (picked != null) {
                            setModalState(() {
                              startDate = picked;
                              if (endDate.isBefore(startDate)) {
                                endDate = startDate;
                              }
                            });
                          }
                        },
                        child: Text(
                          'Mulai: ${AppFormatters.date(startDate)}',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CupertinoButton(
                        color: palette.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        onPressed: () async {
                          dismissKeyboard();
                          final picked = await showGlassDatePicker(
                            context: sheetCtx,
                            initialDateTime: endDate,
                            minimumDate: startDate,
                            mode: GlassDatePickerMode.date,
                          );
                          if (picked != null) {
                            setModalState(() => endDate = picked);
                          }
                        },
                        child: Text(
                          'Selesai: ${AppFormatters.date(endDate)}',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in TripStatus.values)
                      GlassToggle.button(
                        value: status == s,
                        surfaceStyle: GlassSurfaceStyle.solid,
                        label: s.label,
                        activeColor: palette.accent,
                        onChanged: (_) => setModalState(() => status = s),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                GlassTextField(
                  controller: notesCtrl,
                  placeholder: 'Catatan perjalanan (opsional)',
                  maxLines: 2,
                ),
                const SizedBox(height: AppSpace.md),
                SizedBox(
                  width: double.infinity,
                  child: CupertinoButton(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    onPressed: () async {
                      dismissKeyboard();
                      final nameErr = AppValidators.requiredText(
                        nameCtrl.text,
                        'Nama perjalanan',
                      );
                      final partErr = AppValidators.positiveInt(
                        participantCtrl.text,
                        'Jumlah peserta',
                      );
                      final budErr = AppValidators.nonNegativeNumber(
                        budgetCtrl.text,
                        'Anggaran',
                      );
                      final dateErr =
                          AppValidators.dateRange(startDate, endDate);
                      final err = nameErr ?? partErr ?? budErr ?? dateErr;
                      if (err != null) {
                        GlassToast.show(
                          sheetCtx,
                          message: err,
                          type: GlassToastType.warning,
                        );
                        return;
                      }

                      final participants =
                          int.parse(participantCtrl.text.trim());
                      final budgetVal = double.parse(budgetCtrl.text.trim());

                      try {
                        if (editing == null) {
                          await tp.createTrip(
                            tripName: nameCtrl.text,
                            startDate: startDate,
                            endDate: endDate,
                            participantCount: participants,
                            budget: budgetVal,
                            status: status,
                            notes: notesCtrl.text,
                          );
                        } else {
                          await tp.updateTrip(
                            tripId: editing.id,
                            tripName: nameCtrl.text,
                            startDate: startDate,
                            endDate: endDate,
                            participantCount: participants,
                            budget: budgetVal,
                            status: status,
                            notes: notesCtrl.text,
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
                      editing == null ? 'Simpan Perjalanan' : 'Perbarui',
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

  Future<void> _confirmDeleteTrip(TripModel trip) async {
    final tp = context.read<TripProvider>();
    await GlassDialog.show(
      context: context,
      title: 'Hapus Perjalanan?',
      message:
          'Perjalanan "${trip.tripName}" beserta itinerary, budget, dan pengeluaran terkait akan dihapus.',
      actions: [
        GlassDialogAction(
          label: 'Batal',
          onPressed: () => Navigator.of(context).pop(),
        ),
        GlassDialogAction(
          label: 'Hapus',
          isDestructive: true,
          onPressed: () async {
            Navigator.of(context).pop();
            await tp.deleteTrip(trip.id);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final tp = context.watch<TripProvider>();
    final trips = _statusFilter == null
        ? tp.trips
        : tp.trips.where((t) => t.status == _statusFilter).toList();

    return Stack(
      children: [
        Positioned.fill(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.md,
              AppSpace.sm,
              AppSpace.md,
              156,
            ),
            children: [
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GlassToggle.button(
                        value: _statusFilter == null,
                        surfaceStyle: GlassSurfaceStyle.solid,
                        label: 'Semua',
                        activeColor: palette.accent,
                        onChanged: (_) => setState(() => _statusFilter = null),
                      ),
                    ),
                    for (final s in TripStatus.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GlassToggle.button(
                          value: _statusFilter == s,
                          surfaceStyle: GlassSurfaceStyle.solid,
                          label: s.label,
                          activeColor: palette.accent,
                          onChanged: (_) => setState(() => _statusFilter = s),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              if (tp.loadingTrips)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: LoadingStateView(message: 'Memuat perjalananmu...'),
                )
              else if (trips.isEmpty)
                EmptyStateView(
                  icon: CupertinoIcons.briefcase,
                  title: 'Belum Ada Perjalanan',
                  message:
                      'Buat rencana perjalanan pertamamu untuk mengatur itinerary, anggaran, pengeluaran, dan rute wisata.',
                  actionLabel: 'Buat Perjalanan',
                  onAction: () => _openTripFormSheet(),
                )
              else
                for (final trip in trips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.sm),
                    child: GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          CupertinoPageRoute<void>(
                            builder: (_) => TripDetailScreen(trip: trip),
                          ),
                        );
                      },
                      child: Container(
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
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                StatusBadge(
                                  label: trip.status.label,
                                  backgroundColor: palette.surfaceMuted,
                                  foregroundColor: palette.textPrimary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${AppFormatters.dateRange(trip.startDate, trip.endDate)} '
                              '(${Sc3Calculator.calculateTripDurationDays(startDate: trip.startDate, endDate: trip.endDate)} hari) • '
                              '${trip.participantCount} peserta',
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  'Anggaran: ${AppFormatters.currency(trip.budget)}',
                                  style: TextStyle(
                                    color: palette.accent,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Spacer(),
                                CupertinoButton(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  minimumSize: const Size(32, 32),
                                  onPressed: () =>
                                      _openTripFormSheet(editing: trip),
                                  child: Icon(
                                    CupertinoIcons.pencil,
                                    size: 18,
                                    color: palette.textSecondary,
                                  ),
                                ),
                                CupertinoButton(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  minimumSize: const Size(32, 32),
                                  onPressed: () => _confirmDeleteTrip(trip),
                                  child: Icon(
                                    CupertinoIcons.trash,
                                    size: 18,
                                    color: palette.danger,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 84,
          child: Center(
            child: FloatingGlassPill(
              label: 'Buat Perjalanan',
              icon: CupertinoIcons.plus,
              onPressed: () => _openTripFormSheet(),
            ),
          ),
        ),
      ],
    );
  }
}
