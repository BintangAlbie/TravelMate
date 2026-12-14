import 'package:flutter/cupertino.dart';
import 'package:latlong2/latlong.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/sc3_calculator.dart';
import '../../../data/models/destination_model.dart';
import '../../../data/models/review_model.dart';
import '../../../data/services/booking_service.dart';
import '../../../data/services/review_service.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../budget/screens/trip_simulator_screen.dart';
import '../../explore/providers/destination_provider.dart';
import '../../maps/screens/maps_route_screen.dart';
import '../../trip/providers/trip_provider.dart';
import '../../wallet/screens/wallet_topup_screen.dart';
import '../../weather/screens/weather_screen.dart';

class DestinationDetailScreen extends StatefulWidget {
  const DestinationDetailScreen({super.key, required this.destination});

  final DestinationModel destination;

  @override
  State<DestinationDetailScreen> createState() =>
      _DestinationDetailScreenState();
}

class _DestinationDetailScreenState extends State<DestinationDetailScreen> {
  final _reviewService = ReviewService();
  final _bookingService = BookingService();
  final _commentController = TextEditingController();
  double _reviewRating = 5;
  int _ticketVisitors = 2;
  bool _submittingReview = false;

  void _openOnlineBookingSheet() {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;
    final dest = widget.destination;

    var visitDate = DateTime.now().add(const Duration(days: 1));
    var visitors = _ticketVisitors;
    final notesCtrl = TextEditingController();
    var submitting = false;

    showAppModalSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final total = Sc3Calculator.calculateTicketCost(
              ticketPrice: dest.ticketPrice,
              visitorCount: visitors,
            );
            final currentBalance =
                ctx.watch<AuthProvider>().currentUser?.balance ?? 0;
            final saldoCukup = currentBalance >= total;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppModalHeader(
                  title: 'Daftar / Pesan Tiket Online',
                  subtitle: dest.name,
                ),
                const SizedBox(height: AppSpace.sm),
                CupertinoButton(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  onPressed: () async {
                    dismissKeyboard();
                    final picked = await showGlassDatePicker(
                      context: sheetCtx,
                      initialDateTime: visitDate,
                      minimumDate: DateTime.now(),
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
                        size: 17,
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
                      child: Text(
                        'Jumlah Pengunjung: $visitors orang',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onPressed: visitors > 1
                          ? () => setModalState(() => visitors--)
                          : null,
                      child: const Icon(CupertinoIcons.minus_circle, size: 24),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onPressed: () => setModalState(() => visitors++),
                      child: const Icon(CupertinoIcons.plus_circle, size: 24),
                    ),
                  ],
                ),
                  const SizedBox(height: 6),
                  GlassTextField(
                    controller: notesCtrl,
                    placeholder: 'Catatan untuk pengelola (opsional)',
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: saldoCukup
                          ? palette.surfaceMuted
                          : palette.warningSurface,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Total Harga Tiket',
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              AppFormatters.currency(total),
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                saldoCukup
                                    ? 'Saldo Anda: ${AppFormatters.currency(currentBalance)} (Cukup)'
                                    : 'Saldo kurang! Sisa: ${AppFormatters.currency(currentBalance)}',
                                style: TextStyle(
                                  color: saldoCukup
                                      ? palette.success
                                      : palette.onWarningSurface,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (!saldoCukup)
                              CupertinoButton(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                minimumSize: const Size(26, 26),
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
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      onPressed: submitting || !saldoCukup
                          ? null
                          : () async {
                              setModalState(() => submitting = true);
                              try {
                                final booking =
                                    await _bookingService.createOnlineBooking(
                                  userId: user.uid,
                                  userName: user.name.isEmpty
                                      ? user.email
                                      : user.name,
                                  userEmail: user.email,
                                  destination: dest,
                                  visitDate: visitDate,
                                  visitorCount: visitors,
                                  notes: notesCtrl.text,
                                );
                                if (!sheetCtx.mounted) return;
                                Navigator.of(sheetCtx).pop();
                                if (!mounted) return;
                                GlassToast.show(
                                  context,
                                  message:
                                      'Berhasil daftar online! Kode tiket: ${booking.bookingCode}',
                                  type: GlassToastType.success,
                                );
                              } on AppException catch (e) {
                                if (ctx.mounted) {
                                  setModalState(() => submitting = false);
                                  GlassToast.show(
                                    sheetCtx,
                                    message: e.message,
                                    type: GlassToastType.error,
                                  );
                                }
                              }
                            },
                      child: submitting
                          ? CupertinoActivityIndicator(color: palette.onAccent)
                          : Text(
                              'Bayar Pakai Saldo & Daftar Online',
                              style: TextStyle(
                                color: palette.onAccent,
                                fontWeight: FontWeight.w700,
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
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;
    if (_commentController.text.trim().isEmpty) {
      GlassToast.show(
        context,
        message: 'Tulis komentar ulasan terlebih dahulu.',
        type: GlassToastType.warning,
      );
      return;
    }

    setState(() => _submittingReview = true);
    try {
      await _reviewService.addReview(
        userId: user.uid,
        userName: user.name,
        destinationId: widget.destination.id,
        rating: _reviewRating,
        comment: _commentController.text,
      );
      _commentController.clear();
      if (!mounted) return;
      GlassToast.show(
        context,
        message: 'Ulasan berhasil ditambahkan.',
        type: GlassToastType.success,
      );
    } on AppException catch (e) {
      if (!mounted) return;
      GlassToast.show(context, message: e.message, type: GlassToastType.error);
    } finally {
      if (mounted) setState(() => _submittingReview = false);
    }
  }

  Future<void> _addToTrip() async {
    final tripProvider = context.read<TripProvider>();
    final trips = tripProvider.trips;
    if (trips.isEmpty) {
      GlassToast.show(
        context,
        message: 'Buat perjalanan dulu di tab Trip sebelum menambahkan destinasi.',
        type: GlassToastType.info,
      );
      return;
    }

    final targetTrip = tripProvider.selectedTrip ?? trips.first;
    try {
      await tripProvider.addItineraryItem(
        tripId: targetTrip.id,
        destinationId: widget.destination.id,
        visitDate: targetTrip.startDate,
        startTime: '09:00',
        endTime: '11:00',
        durationMinutes: 120,
        notes: 'Ditambahkan dari Detail Destinasi',
      );
      if (!mounted) return;
      GlassToast.show(
        context,
        message: 'Ditambahkan ke itinerary "${targetTrip.tripName}".',
        type: GlassToastType.success,
      );
    } on AppException catch (e) {
      if (!mounted) return;
      GlassToast.show(context, message: e.message, type: GlassToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final destProvider = context.watch<DestinationProvider>();
    final currentUser = context.watch<AuthProvider>().currentUser;
    final dest = widget.destination;
    final isFav = destProvider.isFavorite(dest.id);
    final categoryName = destProvider.categoryNameOf(dest.categoryId);

    // SC3 #5 — Perhitungan Biaya Tiket = Harga Tiket × Jumlah Pengunjung
    final ticketTotal = Sc3Calculator.calculateTicketCost(
      ticketPrice: dest.ticketPrice,
      visitorCount: _ticketVisitors,
    );

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: Text(
          dest.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: palette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          GlassIconButton(
            icon: Icon(
              isFav ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
              color: isFav ? palette.danger : palette.textPrimary,
            ),
            onPressed: () => destProvider.toggleFavorite(dest.id),
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: dismissKeyboard,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.md,
            AppSpace.sm,
            AppSpace.md,
            AppSpace.xl,
          ),
        children: [
          // Cover Foto / Visual Header
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: dest.coverImage != null
                ? Image.network(
                    dest.coverImage!,
                    height: 210,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _PlaceholderBanner(
                      palette: palette,
                      title: categoryName,
                    ),
                  )
                : _PlaceholderBanner(palette: palette, title: categoryName),
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Text(
                categoryName.toUpperCase(),
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const Spacer(),
              Icon(
                CupertinoIcons.star_fill,
                size: 15,
                color: palette.warning,
              ),
              const SizedBox(width: 4),
              Text(
                '${dest.rating.toStringAsFixed(1)} (${dest.reviewCount} ulasan)',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            dest.name,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            dest.address,
            style: TextStyle(color: palette.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: AppSpace.md),
          // Informasi Utama
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            children: [
              GlassListTile(
                leading: Icon(CupertinoIcons.ticket, color: palette.accent),
                title: Text('Harga Tiket', style: TextStyle(color: palette.textPrimary)),
                trailing: Text(
                  dest.ticketPrice == 0
                      ? 'Gratis'
                      : AppFormatters.currency(dest.ticketPrice),
                  style: TextStyle(
                    color: palette.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              GlassListTile(
                leading: Icon(CupertinoIcons.clock, color: palette.accent),
                title: Text('Jam Operasional', style: TextStyle(color: palette.textPrimary)),
                trailing: Text(
                  dest.openingHours,
                  style: TextStyle(color: palette.textSecondary, fontSize: 13),
                ),
              ),
              GlassListTile(
                leading: Icon(CupertinoIcons.map_pin_ellipse, color: palette.accent),
                title: Text('Koordinat', style: TextStyle(color: palette.textPrimary)),
                trailing: Text(
                  '${dest.latitude.toStringAsFixed(4)}, ${dest.longitude.toStringAsFixed(4)}',
                  style: TextStyle(color: palette.textSecondary, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          // Tombol Utama Daftar / Pesan Tiket Online (Validasi Saldo)
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              color: palette.accent,
              borderRadius: BorderRadius.circular(AppRadius.control),
              padding: const EdgeInsets.symmetric(vertical: 14),
              onPressed: _openOnlineBookingSheet,
              child: Text(
                'Daftar / Pesan Tiket Online',
                style: TextStyle(
                  color: palette.onAccent,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Aksi Cepat (Peta, Cuaca, Tambah ke Trip)
          Row(
            children: [
              Expanded(
                child: CupertinoButton(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  onPressed: _addToTrip,
                  child: Text(
                    '+ Ke Itinerary',
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CupertinoButton(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onPressed: () {
                  Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) => MapsRouteScreen(
                        initialWaypoints: [
                          MapWaypoint(
                            label: dest.name,
                            point: LatLng(dest.latitude, dest.longitude),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: Icon(CupertinoIcons.map, color: palette.textPrimary, size: 19),
              ),
              const SizedBox(width: 8),
              CupertinoButton(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onPressed: () {
                  Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) => WeatherScreen(
                        initialLatitude: dest.latitude,
                        initialLongitude: dest.longitude,
                        initialLabel: dest.name,
                      ),
                    ),
                  );
                },
                child: Icon(
                  CupertinoIcons.cloud_sun,
                  color: palette.textPrimary,
                  size: 19,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          // Simulasi Biaya Tiket SC3 #5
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
                  'Simulasi Biaya Tiket',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Pengunjung: $_ticketVisitors orang',
                      style: TextStyle(color: palette.textSecondary, fontSize: 14),
                    ),
                    const Spacer(),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      onPressed: _ticketVisitors > 1
                          ? () => setState(() => _ticketVisitors--)
                          : null,
                      child: const Icon(CupertinoIcons.minus_circle, size: 22),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      onPressed: () => setState(() => _ticketVisitors++),
                      child: const Icon(CupertinoIcons.plus_circle, size: 22),
                    ),
                  ],
                ),
                Text(
                  'Total Tiket: ${AppFormatters.currency(ticketTotal)}',
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: CupertinoButton(
                    color: palette.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    onPressed: () {
                      Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => TripSimulatorScreen(
                            initialDestination: dest,
                          ),
                        ),
                      );
                    },
                    child: Text(
                      'Simulasi Jarak, BBM & Total Biaya ke Sini →',
                      style: TextStyle(
                        color: palette.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Text(
            'Deskripsi',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            dest.description,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          if (dest.facilities.isNotEmpty) ...[
            const SizedBox(height: AppSpace.lg),
            Text(
              'Fasilitas',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in dest.facilities)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: palette.border),
                    ),
                    child: Text(
                      f,
                      style: TextStyle(color: palette.textPrimary, fontSize: 13),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          Text(
            'Ulasan Wisatawan',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpace.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Rating: ${_reviewRating.toStringAsFixed(0)} / 5',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        for (var star = 1; star <= 5; star++)
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            minimumSize: const Size(32, 32),
                            onPressed: () =>
                                setState(() => _reviewRating = star.toDouble()),
                            child: Icon(
                              star <= _reviewRating
                                  ? CupertinoIcons.star_fill
                                  : CupertinoIcons.star,
                              size: 20,
                              color: palette.warning,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GlassTextField(
                      controller: _commentController,
                      placeholder: 'Bagikan pengalaman kunjunganmu...',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: CupertinoButton(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        onPressed: _submittingReview ? null : _submitReview,
                        child: _submittingReview
                            ? CupertinoActivityIndicator(color: palette.onAccent)
                            : Text(
                                'Kirim Ulasan',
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
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          StreamBuilder<List<ReviewModel>>(
            stream: _reviewService.watchReviewsForDestination(dest.id),
            builder: (context, snapshot) {
              final reviews = snapshot.data ?? const [];
              if (reviews.isEmpty) {
                return Text(
                  'Belum ada ulasan untuk destinasi ini.',
                  style: TextStyle(color: palette.textSecondary, fontSize: 13),
                );
              }
              return GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                children: [
                  for (final r in reviews)
                    GlassListTile(
                      title: Text(
                        '${r.userName} • ★ ${r.rating.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        '${r.comment}\n${AppFormatters.date(r.createdAt)}',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      trailing: currentUser?.uid == r.userId
                          ? CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () => _reviewService.deleteReview(r.id),
                              child: Icon(
                                CupertinoIcons.trash,
                                size: 18,
                                color: palette.danger,
                              ),
                            )
                          : null,
                    ),
                ],
              );
            },
          ),
        ],
      ),
      ),
    );
  }
}

class _PlaceholderBanner extends StatelessWidget {
  const _PlaceholderBanner({required this.palette, required this.title});

  final AppPalette palette;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      width: double.infinity,
      color: palette.surfaceMuted,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.photo, size: 36, color: palette.textSecondary),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              color: palette.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
