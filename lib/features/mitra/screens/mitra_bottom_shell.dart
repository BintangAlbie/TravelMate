import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/destination_model.dart';
import '../../../data/models/withdraw_request_model.dart';
import '../../../data/services/booking_service.dart';
import '../../../data/services/destination_service.dart';
import '../../../data/services/geocoding_service.dart';
import '../../../data/services/withdraw_service.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/theme_provider.dart';
import '../../explore/providers/destination_provider.dart';

/// Navigasi Pengelola Destinasi / Mitra Wisata (4 tab Liquid Glass dengan tema Teal terpadu + badge MITRA).
class MitraBottomShell extends StatefulWidget {
  const MitraBottomShell({super.key});

  @override
  State<MitraBottomShell> createState() => _MitraBottomShellState();
}

class _MitraBottomShellState extends State<MitraBottomShell> {
  final _destService = DestinationService();
  final _bookingService = BookingService();
  final _withdrawService = WithdrawService();
  int _selectedTab = 0;

  static const _titles = ['Ringkasan', 'Tempat Saya', 'Pengunjung', 'Pencairan'];

  Future<void> _confirmLogout() async {
    final auth = context.read<AuthProvider>();
    await GlassDialog.show(
      context: context,
      title: 'Logout Pengelola?',
      message: 'Kamu akan keluar dari Dashboard Mitra Wisata TravelMate.',
      actions: [
        GlassDialogAction(
          label: 'Batal',
          onPressed: () => Navigator.of(context).pop(),
        ),
        GlassDialogAction(
          label: 'Keluar',
          isDestructive: true,
          onPressed: () async {
            Navigator.of(context).pop();
            await auth.signOut();
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context).asMitra();
    final theme = context.watch<ThemeProvider>();
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<List<DestinationModel>>(
      stream: _destService.watchMitraDestinations(user.uid),
      builder: (context, destSnap) {
        final myDestinations = destSnap.data ?? const [];
        return StreamBuilder<List<BookingModel>>(
          stream: _bookingService.watchMitraBookings(user.uid),
          builder: (context, bookSnap) {
            final myBookings = bookSnap.data ?? const [];
            return StreamBuilder<List<WithdrawRequestModel>>(
              stream: _withdrawService.watchMitraWithdraws(user.uid),
              builder: (context, withdrawSnap) {
                final myWithdraws = withdrawSnap.data ?? const [];

                return GlassScaffold(
                  background: ColoredBox(color: palette.canvas),
                  resizeToAvoidBottomInset: false,
                  appBar: GlassAppBar(
                    title: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatusBadge(
                          label: 'MITRA',
                          backgroundColor: palette.accent,
                          foregroundColor: palette.onAccent,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _titles[_selectedTab],
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      GlassIconButton(
                        icon: Icon(
                          theme.isDark
                              ? CupertinoIcons.sun_max
                              : CupertinoIcons.moon,
                          size: 19,
                          color: palette.textPrimary,
                        ),
                        onPressed: theme.toggleTheme,
                      ),
                      GlassIconButton(
                        icon: Icon(
                          CupertinoIcons.square_arrow_right,
                          size: 19,
                          color: palette.danger,
                        ),
                        onPressed: _confirmLogout,
                      ),
                    ],
                  ),
                  bottomBar: GlassTabBar.bottom(
                    selectedIndex: _selectedTab,
                    onTabSelected: (i) {
                      dismissKeyboard();
                      setState(() => _selectedTab = i);
                    },
                    tabs: const [
                      GlassTab(
                        icon: Icon(CupertinoIcons.chart_bar),
                        label: 'Ringkasan',
                      ),
                      GlassTab(
                        icon: Icon(CupertinoIcons.map_pin_ellipse),
                        label: 'Tempat',
                      ),
                      GlassTab(
                        icon: Icon(CupertinoIcons.person_2),
                        label: 'Pengunjung',
                      ),
                      GlassTab(
                        icon: Icon(CupertinoIcons.money_dollar_circle),
                        label: 'Saldo',
                      ),
                    ],
                  ),
                  body: Padding(
                    padding: EdgeInsets.only(
                      top: MediaQuery.paddingOf(context).top + 52,
                    ),
                    child: IndexedStack(
                      index: _selectedTab,
                      children: [
                        _MitraDashboardTab(
                          palette: palette,
                          businessName: user.mitraBusinessName ?? user.name,
                          balance: user.balance,
                          destinations: myDestinations,
                          bookings: myBookings,
                          onOpenWithdraw: () =>
                              setState(() => _selectedTab = 3),
                        ),
                        _MitraDestinationsTab(
                          palette: palette,
                          ownerUid: user.uid,
                          destinations: myDestinations,
                          destinationService: _destService,
                        ),
                        _MitraVisitorsTab(
                          palette: palette,
                          bookings: myBookings,
                          bookingService: _bookingService,
                        ),
                        _MitraWithdrawTab(
                          palette: palette,
                          mitraUid: user.uid,
                          mitraName: user.name.isEmpty ? user.email : user.name,
                          mitraEmail: user.email,
                          balance: user.balance,
                          withdraws: myWithdraws,
                          withdrawService: _withdrawService,
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _MitraDashboardTab extends StatelessWidget {
  const _MitraDashboardTab({
    required this.palette,
    required this.businessName,
    required this.balance,
    required this.destinations,
    required this.bookings,
    required this.onOpenWithdraw,
  });

  final AppPalette palette;
  final String businessName;
  final double balance;
  final List<DestinationModel> destinations;
  final List<BookingModel> bookings;
  final VoidCallback onOpenWithdraw;

  @override
  Widget build(BuildContext context) {
    final totalVisitors = bookings.fold<int>(
      0,
      (sum, b) => sum + b.visitorCount,
    );
    final checkedInVisitors = bookings
        .where((b) => b.status == BookingStatus.checkedIn)
        .fold<int>(0, (sum, b) => sum + b.visitorCount);
    final totalRevenue = bookings.fold<double>(
      0,
      (sum, b) => sum + b.totalPrice,
    );

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120 + keyboardInset,
      ),
      children: [
        Text(
          'PENGELOLA DESTINASI TERVERIFIKASI',
          style: TextStyle(
            color: palette.accent,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          businessName,
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: palette.accent,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SALDO PENDAPATAN MITRA',
                      style: TextStyle(
                        color: palette.onAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppFormatters.currency(balance),
                      style: TextStyle(
                        color: palette.onAccent,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total penjualan tiket: ${AppFormatters.currency(totalRevenue)}',
                      style: TextStyle(color: palette.onAccent, fontSize: 12),
                    ),
                  ],
                ),
              ),
              CupertinoButton(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onPressed: onOpenWithdraw,
                child: Text(
                  'Cairkan',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            Expanded(
              child: _MitraStatCard(
                palette: palette,
                label: 'Total Pengunjung',
                value: '$totalVisitors org',
                subtitle: '${bookings.length} pendaftaran online',
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: _MitraStatCard(
                palette: palette,
                label: 'Sudah Check-In',
                value: '$checkedInVisitors org',
                subtitle: '${destinations.length} tempat wisata',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'PENDAFTAR ONLINE TERBARU',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: bookings.isEmpty
              ? [
                  GlassListTile(
                    title: Text(
                      'Belum ada wisatawan yang mendaftar online.',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ),
                ]
              : [
                  for (final b in bookings.take(5))
                    GlassListTile(
                      title: Text(
                        '${b.userName} (${b.visitorCount} org)',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${b.destinationName} • ${AppFormatters.date(b.visitDate)} • ${b.bookingCode}',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: Text(
                        AppFormatters.compactCurrency(b.totalPrice),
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

class _MitraDestinationsTab extends StatelessWidget {
  const _MitraDestinationsTab({
    required this.palette,
    required this.ownerUid,
    required this.destinations,
    required this.destinationService,
  });

  final AppPalette palette;
  final String ownerUid;
  final List<DestinationModel> destinations;
  final DestinationService destinationService;

  void _openDestinationForm(BuildContext context, {DestinationModel? editing}) {
    final geocoding = GeocodingService();
    final categories = context.read<DestinationProvider>().categories;
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final descCtrl = TextEditingController(text: editing?.description ?? '');
    final addrCtrl = TextEditingController(text: editing?.address ?? '');
    final latCtrl = TextEditingController(
      text: editing != null ? editing.latitude.toString() : '-6.9025',
    );
    final lonCtrl = TextEditingController(
      text: editing != null ? editing.longitude.toString() : '107.6188',
    );
    final priceCtrl = TextEditingController(
      text: editing != null ? editing.ticketPrice.toStringAsFixed(0) : '25000',
    );
    final quotaCtrl = TextEditingController(
      text: '${editing?.dailyQuota ?? 100}',
    );
    final hoursCtrl = TextEditingController(
      text: editing?.openingHours ?? '07:00 - 17:00',
    );
    final facilitiesCtrl = TextEditingController(
      text: editing?.facilities.join(', ') ?? 'Parkir, Toilet, Saung',
    );
    final imageCtrl = TextEditingController(text: editing?.coverImage ?? '');
    var selectedCategoryId = editing?.categoryId ??
        (categories.isNotEmpty ? categories.first.id : 'umum');
    var searchingCoord = false;

    showAppModalSheet<void>(
      context: context,
      isFullSheet: true,
      builder: (sheetCtx) {
        final p = AppPalette.ofContext(sheetCtx).asMitra();
        return StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppModalHeader(
                title: editing == null
                    ? 'Daftarkan Tempat Wisata Baru'
                    : 'Edit Tempat Wisata',
              ),
              const SizedBox(height: 4),
              Text(
                'Tempat wisata baru berstatus Draft hingga diverifikasi & dipublikasikan oleh Admin.',
                style: TextStyle(color: p.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: AppSpace.sm),
              if (categories.isNotEmpty) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final c in categories)
                      GlassToggle.button(
                        value: selectedCategoryId == c.id,
                        surfaceStyle: GlassSurfaceStyle.solid,
                        label: c.name,
                        activeColor: p.accent,
                        onChanged: (_) =>
                            setModalState(() => selectedCategoryId = c.id),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
              ],
              GlassTextField(
                controller: nameCtrl,
                placeholder: 'Nama tempat (mis. Curug Cikaso)',
              ),
              const SizedBox(height: AppSpace.sm),
              GlassTextField(
                controller: descCtrl,
                placeholder: 'Deskripsi tempat wisata',
                maxLines: 3,
              ),
              const SizedBox(height: AppSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: GlassTextField(
                      controller: addrCtrl,
                      placeholder: 'Alamat lengkap',
                    ),
                  ),
                  const SizedBox(width: 8),
                  CupertinoButton(
                    color: p.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    padding: const EdgeInsets.all(11),
                    onPressed: searchingCoord
                        ? null
                        : () async {
                            final q = addrCtrl.text.trim().isNotEmpty
                                ? addrCtrl.text.trim()
                                : nameCtrl.text.trim();
                            if (q.length < 3) return;
                            setModalState(() => searchingCoord = true);
                            try {
                              final res = await geocoding.searchLocation(q);
                              if (res.isNotEmpty) {
                                latCtrl.text =
                                    res.first.latitude.toStringAsFixed(5);
                                lonCtrl.text =
                                    res.first.longitude.toStringAsFixed(5);
                              }
                            } catch (_) {}
                            if (ctx.mounted) {
                              setModalState(() => searchingCoord = false);
                            }
                          },
                    child: searchingCoord
                        ? const CupertinoActivityIndicator()
                        : Icon(
                            CupertinoIcons.location_fill,
                            size: 18,
                            color: p.accent,
                          ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: GlassTextField(
                      controller: latCtrl,
                      placeholder: 'Latitude',
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GlassTextField(
                      controller: lonCtrl,
                      placeholder: 'Longitude',
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: GlassTextField(
                      controller: priceCtrl,
                      placeholder: 'Harga tiket (Rp)',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GlassTextField(
                      controller: quotaCtrl,
                      placeholder: 'Kuota/hari',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              GlassTextField(
                controller: hoursCtrl,
                placeholder: 'Jam operasional (mis. 07:00 - 17:00)',
              ),
              const SizedBox(height: AppSpace.sm),
              GlassTextField(
                controller: facilitiesCtrl,
                placeholder: 'Fasilitas (pisahkan dengan koma)',
              ),
              const SizedBox(height: AppSpace.sm),
              GlassTextField(
                controller: imageCtrl,
                placeholder: 'URL Foto tempat (opsional)',
              ),
              const SizedBox(height: AppSpace.lg),
              SizedBox(
                width: double.infinity,
                child: CupertinoButton(
                  color: p.accent,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  onPressed: () async {
                    final err = AppValidators.requiredText(
                          nameCtrl.text,
                          'Nama tempat',
                        ) ??
                        AppValidators.latitude(latCtrl.text) ??
                        AppValidators.longitude(lonCtrl.text) ??
                        AppValidators.nonNegativeNumber(
                          priceCtrl.text,
                          'Harga tiket',
                        );
                    if (err != null) {
                      GlassToast.show(
                        sheetCtx,
                        message: err,
                        type: GlassToastType.warning,
                      );
                      return;
                    }

                    final facilities = facilitiesCtrl.text
                        .split(',')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();
                    final imageUrls = imageCtrl.text.trim().isNotEmpty
                        ? [imageCtrl.text.trim()]
                        : const <String>[];
                    final quota = int.tryParse(quotaCtrl.text.trim()) ?? 100;

                    try {
                      if (editing == null) {
                        await destinationService.createDestination(
                          categoryId: selectedCategoryId,
                          ownerId: ownerUid,
                          name: nameCtrl.text,
                          description: descCtrl.text,
                          address: addrCtrl.text,
                          latitude: double.parse(latCtrl.text.trim()),
                          longitude: double.parse(lonCtrl.text.trim()),
                          ticketPrice: double.parse(priceCtrl.text.trim()),
                          openingHours: hoursCtrl.text,
                          dailyQuota: quota <= 0 ? 50 : quota,
                          imageUrls: imageUrls,
                          facilities: facilities,
                          status: DestinationStatus.draft,
                        );
                      } else {
                        await destinationService.updateDestination(
                          id: editing.id,
                          categoryId: selectedCategoryId,
                          name: nameCtrl.text,
                          description: descCtrl.text,
                          address: addrCtrl.text,
                          latitude: double.parse(latCtrl.text.trim()),
                          longitude: double.parse(lonCtrl.text.trim()),
                          ticketPrice: double.parse(priceCtrl.text.trim()),
                          openingHours: hoursCtrl.text,
                          dailyQuota: quota <= 0 ? 50 : quota,
                          imageUrls: imageUrls,
                          facilities: facilities,
                          status: editing.status,
                        );
                      }
                      if (!sheetCtx.mounted) return;
                      Navigator.of(sheetCtx).pop();
                      GlassToast.show(
                        context,
                        message: editing == null
                            ? 'Tempat wisata diajukan! Menunggu publikasi Admin.'
                            : 'Data tempat wisata diperbarui.',
                        type: GlassToastType.success,
                      );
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
                    editing == null ? 'Ajukan Tempat Wisata' : 'Simpan',
                    style: TextStyle(
                      color: p.onAccent,
                      fontWeight: FontWeight.w700,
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
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120 + keyboardInset,
      ),
      children: [
        CupertinoButton(
          color: palette.accent,
          borderRadius: BorderRadius.circular(AppRadius.control),
          padding: const EdgeInsets.symmetric(vertical: 12),
          onPressed: () => _openDestinationForm(context),
          child: Text(
            '+ Daftarkan Tempat Wisata',
            style: TextStyle(
              color: palette.onAccent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        if (destinations.isEmpty)
          EmptyStateView(
            icon: CupertinoIcons.map_pin_ellipse,
            title: 'Belum Ada Tempat Wisata',
            message:
                'Daftarkan curug atau objek wisatamu agar wisatawan bisa memesan tiket secara online.',
            actionLabel: 'Daftarkan Sekarang',
            onAction: () => _openDestinationForm(context),
          )
        else
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            header: Text(
              'TEMPAT WISATA MILIK SAYA (${destinations.length})',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: [
              for (final d in destinations)
                GlassListTile(
                  title: Text(
                    d.name,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${AppFormatters.currency(d.ticketPrice)} • Kuota ${d.dailyQuota}/hari',
                    style: TextStyle(color: palette.textSecondary, fontSize: 12),
                  ),
                  onTap: () => _openDestinationForm(context, editing: d),
                  trailing: StatusBadge(
                    label: d.status == DestinationStatus.published
                        ? 'Tayang'
                        : 'Menunggu ACC',
                    backgroundColor: d.status == DestinationStatus.published
                        ? palette.success
                        : palette.warningSurface,
                    foregroundColor: d.status == DestinationStatus.published
                        ? palette.onSuccess
                        : palette.onWarningSurface,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _MitraVisitorsTab extends StatelessWidget {
  const _MitraVisitorsTab({
    required this.palette,
    required this.bookings,
    required this.bookingService,
  });

  final AppPalette palette;
  final List<BookingModel> bookings;
  final BookingService bookingService;

  @override
  Widget build(BuildContext context) {
    final totalOrang = bookings.fold<int>(0, (sum, b) => sum + b.visitorCount);

    if (bookings.isEmpty) {
      return const EmptyStateView(
        icon: CupertinoIcons.person_2,
        title: 'Belum Ada Pengunjung Terdaftar',
        message:
            'Setiap wisatawan yang mendaftar online ke tempat wisatamu akan langsung tampil di sini.',
      );
    }

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120 + keyboardInset,
      ),
      children: [
        Text(
          'Total ${bookings.length} transaksi • $totalOrang pengunjung terdaftar online',
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'DAFTAR PENGUNJUNG ONLINE',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: [
            for (final b in bookings)
              GlassListTile(
                title: Text(
                  '${b.userName} • ${b.visitorCount} org (${b.bookingCode})',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  '${b.destinationName}\n${AppFormatters.date(b.visitDate)} • ${AppFormatters.currency(b.totalPrice)}',
                  style: TextStyle(color: palette.textSecondary, fontSize: 12),
                ),
                trailing: b.status == BookingStatus.checkedIn
                    ? StatusBadge(
                        label: 'Hadir',
                        icon: CupertinoIcons.checkmark_seal_fill,
                        backgroundColor: palette.success,
                        foregroundColor: palette.onSuccess,
                      )
                    : CupertinoButton(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        onPressed: () async {
                          await bookingService.markCheckedIn(b.id);
                          if (!context.mounted) return;
                          GlassToast.show(
                            context,
                            message:
                                '${b.userName} (${b.bookingCode}) ditandai sudah hadir.',
                            type: GlassToastType.success,
                          );
                        },
                        child: Text(
                          'Check-In',
                          style: TextStyle(
                            color: palette.onAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ),
          ],
        ),
      ],
    );
  }
}

class _MitraWithdrawTab extends StatefulWidget {
  const _MitraWithdrawTab({
    required this.palette,
    required this.mitraUid,
    required this.mitraName,
    required this.mitraEmail,
    required this.balance,
    required this.withdraws,
    required this.withdrawService,
  });

  final AppPalette palette;
  final String mitraUid;
  final String mitraName;
  final String mitraEmail;
  final double balance;
  final List<WithdrawRequestModel> withdraws;
  final WithdrawService withdrawService;

  @override
  State<_MitraWithdrawTab> createState() => _MitraWithdrawTabState();
}

class _MitraWithdrawTabState extends State<_MitraWithdrawTab> {
  final _amountCtrl = TextEditingController();
  final _accountNumberCtrl = TextEditingController();
  final _accountHolderCtrl = TextEditingController();
  String _selectedBank = 'BCA';
  bool _submitting = false;

  static const _banks = ['BCA', 'BRI', 'Mandiri', 'BNI', 'DANA', 'GoPay'];

  @override
  void dispose() {
    _amountCtrl.dispose();
    _accountNumberCtrl.dispose();
    _accountHolderCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitWithdraw() async {
    final amount = double.tryParse(
          _amountCtrl.text.replaceAll('.', '').replaceAll(',', '').trim(),
        ) ??
        0;
    if (amount < WithdrawService.minWithdrawAmount) {
      GlassToast.show(
        context,
        message: 'Minimal pencairan saldo adalah Rp 20.000.',
        type: GlassToastType.warning,
      );
      return;
    }
    if (amount > widget.balance) {
      GlassToast.show(
        context,
        message: 'Saldo Mitra tidak mencukupi untuk nominal tersebut.',
        type: GlassToastType.error,
      );
      return;
    }
    if (_accountNumberCtrl.text.trim().length < 5 ||
        _accountHolderCtrl.text.trim().isEmpty) {
      GlassToast.show(
        context,
        message: 'Lengkapi nomor rekening/e-wallet dan nama pemilik.',
        type: GlassToastType.warning,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await widget.withdrawService.submitWithdrawRequest(
        mitraId: widget.mitraUid,
        mitraName: widget.mitraName,
        mitraEmail: widget.mitraEmail,
        amount: amount,
        bankName: _selectedBank,
        accountNumber: _accountNumberCtrl.text,
        accountHolder: _accountHolderCtrl.text,
      );
      _amountCtrl.clear();
      if (!mounted) return;
      GlassToast.show(
        context,
        message: 'Pengajuan pencairan dikirim! Menunggu transfer & ACC Admin.',
        type: GlassToastType.success,
      );
    } on AppException catch (e) {
      if (!mounted) return;
      GlassToast.show(context, message: e.message, type: GlassToastType.error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120 + keyboardInset,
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
              Text(
                'Saldo Tersedia untuk Dicairkan',
                style: TextStyle(color: palette.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                AppFormatters.currency(widget.balance),
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'AJUKAN PENCAIRAN SALDO (WITHDRAW)',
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
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final bank in _banks)
                        GlassToggle.button(
                          value: _selectedBank == bank,
                          surfaceStyle: GlassSurfaceStyle.solid,
                          label: bank,
                          activeColor: palette.accent,
                          onChanged: (_) => setState(() => _selectedBank = bank),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),
                  GlassTextField(
                    controller: _amountCtrl,
                    placeholder: 'Nominal pencairan (min. Rp 20.000)',
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  GlassTextField(
                    controller: _accountNumberCtrl,
                    placeholder: 'Nomor rekening / nomor $_selectedBank',
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  GlassTextField(
                    controller: _accountHolderCtrl,
                    placeholder: 'Nama pemilik rekening',
                  ),
                  const SizedBox(height: AppSpace.md),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      onPressed: _submitting ? null : _submitWithdraw,
                      child: _submitting
                          ? CupertinoActivityIndicator(color: palette.onAccent)
                          : Text(
                              'Ajukan Pencairan Saldo',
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
          ],
        ),
        const SizedBox(height: AppSpace.md),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'RIWAYAT PENCAIRAN (${widget.withdraws.length})',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          children: widget.withdraws.isEmpty
              ? [
                  GlassListTile(
                    title: Text(
                      'Belum ada riwayat pencairan saldo.',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ),
                ]
              : [
                  for (final w in widget.withdraws)
                    GlassListTile(
                      title: Text(
                        '${AppFormatters.currency(w.amount)} → ${w.bankName}',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${w.accountNumber} (${w.accountHolder}) • ${AppFormatters.date(w.createdAt)}'
                        '${w.adminNote != null && w.adminNote!.isNotEmpty ? '\nAdmin: ${w.adminNote}' : ''}',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: StatusBadge(
                        label: w.status.label,
                        backgroundColor: w.status == WithdrawStatus.approved
                            ? palette.success
                            : (w.status == WithdrawStatus.rejected
                                ? palette.danger
                                : palette.warningSurface),
                        foregroundColor: w.status == WithdrawStatus.approved
                            ? palette.onSuccess
                            : (w.status == WithdrawStatus.rejected
                                ? palette.onDanger
                                : palette.onWarningSurface),
                      ),
                    ),
                ],
        ),
      ],
    );
  }
}

class _MitraStatCard extends StatelessWidget {
  const _MitraStatCard({
    required this.palette,
    required this.label,
    required this.value,
    required this.subtitle,
  });

  final AppPalette palette;
  final String label;
  final String value;
  final String subtitle;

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
          Text(
            label,
            style: TextStyle(color: palette.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(color: palette.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
