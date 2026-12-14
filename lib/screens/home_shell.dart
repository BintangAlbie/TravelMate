import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../core/config/firebase_bootstrap.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_glass_pill.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.brightness,
    required this.onBrightnessChanged,
  });

  final Brightness brightness;
  final ValueChanged<Brightness> onBrightnessChanged;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedTab = 0;
  int _selectedPeriod = 0;
  bool _notificationsEnabled = true;
  bool _compactMode = false;
  double _refractionPreview = 0.65;

  static const _tabTitles = ['Beranda', 'Komponen', 'Pengaturan'];

  void _toggleBrightness() {
    final next = widget.brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    widget.onBrightnessChanged(next);
  }

  void _openQuickSheet() {
    final palette = AppPalette.of(widget.brightness);

    showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) {
        return CupertinoActionSheet(
          title: Text(
            'Aksi Cepat',
            style: TextStyle(color: palette.textPrimary),
          ),
          message: const Text(
            'Contoh aksi dari floating Liquid Glass pill di atas konten.',
          ),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                setState(() => _selectedTab = 1);
              },
              child: const Text('Buka Tab Komponen'),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _toggleBrightness();
              },
              child: Text(
                widget.brightness == Brightness.dark
                    ? 'Ganti ke Mode Terang'
                    : 'Ganti ke Mode Gelap',
              ),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(sheetContext).pop(),
            child: const Text('Tutup'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(widget.brightness);

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      appBar: GlassAppBar(
        title: Text(
          _tabTitles[_selectedTab],
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          GlassButton(
            icon: Icon(
              widget.brightness == Brightness.dark
                  ? CupertinoIcons.sun_max
                  : CupertinoIcons.moon,
              size: 19,
              color: palette.textPrimary,
            ),
            onTap: _toggleBrightness,
            stretch: 0.15,
          ),
        ],
      ),
      bottomBar: GlassTabBar.bottom(
        selectedIndex: _selectedTab,
        onTabSelected: (index) => setState(() => _selectedTab = index),
        tabs: const [
          GlassTab(
            icon: Icon(CupertinoIcons.house),
            label: 'Beranda',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.slider_horizontal_3),
            label: 'Komponen',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.gear),
            label: 'Pengaturan',
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedTab,
        children: [
          _OverviewTab(
            palette: palette,
            onQuickAction: _openQuickSheet,
          ),
          _ComponentsTab(
            palette: palette,
            selectedPeriod: _selectedPeriod,
            onPeriodChanged: (v) => setState(() => _selectedPeriod = v),
            notificationsEnabled: _notificationsEnabled,
            onNotificationsChanged: (v) =>
                setState(() => _notificationsEnabled = v),
            compactMode: _compactMode,
            onCompactModeChanged: (v) => setState(() => _compactMode = v),
            sliderValue: _refractionPreview,
            onSliderChanged: (v) => setState(() => _refractionPreview = v),
            onOpenSheet: _openQuickSheet,
          ),
          _SettingsTab(
            palette: palette,
            isDark: widget.brightness == Brightness.dark,
            onDarkModeChanged: (dark) => widget.onBrightnessChanged(
              dark ? Brightness.dark : Brightness.light,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.palette,
    required this.onQuickAction,
  });

  final AppPalette palette;
  final VoidCallback onQuickAction;

  static const _scheduleItems = [
    (
      title: 'Struktur Navigasi',
      detail: 'GlassScaffold + GlassAppBar + GlassTabBar',
      tag: 'Siap',
    ),
    (
      title: 'Lapisan Liquid Glass',
      detail: 'LiquidGlassLayer & AdaptiveGlass preset iOS 27',
      tag: 'Aktif',
    ),
    (
      title: 'Konten Solid & Kontras AA',
      detail: 'Kartu isi solid agar hierarki visual tetap jelas',
      tag: 'Terverifikasi',
    ),
    (
      title: 'Tema Terang & Gelap',
      detail: 'Toggle langsung dari bilah atas atau Pengaturan',
      tag: 'Sinkron',
    ),
  ];

  @override
  Widget build(BuildContext context) {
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
              Text(
                'TEMPLATE UAS MOBILE',
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                'Mulai bangun fitur utama di atas fondasi Liquid Glass.',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                'Efek kaca dipakai khusus pada chrome mengambang dan tombol aksi utama, sedangkan kartu konten tetap solid agar mudah dibaca.',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 15,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              _FeaturedCard(palette: palette),
              const SizedBox(height: AppSpace.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final stackVertically = constraints.maxWidth < 340;
                  final firstMetric = _MetricBlock(
                    palette: palette,
                    label: 'Permukaan Kaca',
                    value: '2 fokus',
                    caption: 'Tab bar & floating pill',
                  );
                  final secondMetric = _MetricBlock(
                    palette: palette,
                    label: 'Mode Warna',
                    value: palette.isDark ? 'Gelap' : 'Terang',
                    caption: 'Kontras teks ≥ 4.5:1',
                  );

                  if (stackVertically) {
                    return Column(
                      children: [
                        firstMetric,
                        const SizedBox(height: AppSpace.sm),
                        secondMetric,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: firstMetric),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(child: secondMetric),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpace.xl),
              Text(
                'Komponen Siap Pakai',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _scheduleItems.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.md,
                          vertical: 14,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _scheduleItems[i].title,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _scheduleItems[i].detail,
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 13,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpace.sm),
                            Text(
                              _scheduleItems[i].tag,
                              style: TextStyle(
                                color: palette.accent,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (i < _scheduleItems.length - 1)
                        Container(
                          height: 1,
                          margin: const EdgeInsets.symmetric(
                            horizontal: AppSpace.md,
                          ),
                          color: palette.border,
                        ),
                    ],
                  ],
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
              label: 'Aksi Cepat',
              icon: CupertinoIcons.sparkles,
              onPressed: onQuickAction,
            ),
          ),
        ),
      ],
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.accent,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.layers_alt_fill,
                size: 18,
                color: palette.onAccent,
              ),
              const SizedBox(width: 8),
              Text(
                'iOS 27 Liquid Glass',
                style: TextStyle(
                  color: palette.onAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Gulir halaman ini untuk melihat refraksi optik pada bilah navigasi dan tombol kaca di bawah.',
            style: TextStyle(
              color: palette.onAccent,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              height: 1.35,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricBlock extends StatelessWidget {
  const _MetricBlock({
    required this.palette,
    required this.label,
    required this.value,
    required this.caption,
  });

  final AppPalette palette;
  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ComponentsTab extends StatelessWidget {
  const _ComponentsTab({
    required this.palette,
    required this.selectedPeriod,
    required this.onPeriodChanged,
    required this.notificationsEnabled,
    required this.onNotificationsChanged,
    required this.compactMode,
    required this.onCompactModeChanged,
    required this.sliderValue,
    required this.onSliderChanged,
    required this.onOpenSheet,
  });

  final AppPalette palette;
  final int selectedPeriod;
  final ValueChanged<int> onPeriodChanged;
  final bool notificationsEnabled;
  final ValueChanged<bool> onNotificationsChanged;
  final bool compactMode;
  final ValueChanged<bool> onCompactModeChanged;
  final double sliderValue;
  final ValueChanged<double> onSliderChanged;
  final VoidCallback onOpenSheet;

  @override
  Widget build(BuildContext context) {
    final percentage = (sliderValue * 100).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120,
      ),
      children: [
        Text(
          'Kontrol Interaktif',
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Kartu daftar memakai GlassSurfaceStyle.solid sementara kontrol di dalamnya tetap memiliki lensa sentuh Liquid Glass.',
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: 14,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'FILTER & PREFERENSI',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpace.sm),
              child: GlassSegmentedControl(
                segments: const [
                  GlassSegment(label: 'Hari'),
                  GlassSegment(label: 'Minggu'),
                  GlassSegment(label: 'Bulan'),
                ],
                selectedIndex: selectedPeriod,
                onSegmentSelected: onPeriodChanged,
              ),
            ),
            MergeSemantics(
              child: GlassListTile(
                title: Text(
                  'Notifikasi Aktivitas',
                  style: TextStyle(color: palette.textPrimary),
                ),
                trailing: GlassSwitch(
                  value: notificationsEnabled,
                  onChanged: onNotificationsChanged,
                  activeColor: palette.accent,
                ),
              ),
            ),
            MergeSemantics(
              child: GlassListTile(
                title: Text(
                  'Tampilan Ringkas',
                  style: TextStyle(color: palette.textPrimary),
                ),
                trailing: GlassSwitch(
                  value: compactMode,
                  onChanged: onCompactModeChanged,
                  activeColor: palette.accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'SLIDER ($percentage%)',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.md,
                vertical: 14,
              ),
              child: GlassSlider(
                value: sliderValue,
                onChanged: onSliderChanged,
                activeColor: palette.accent,
                label: '$percentage%',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        CupertinoButton(
          color: palette.accent,
          borderRadius: BorderRadius.circular(AppRadius.control),
          padding: const EdgeInsets.symmetric(vertical: 14),
          onPressed: onOpenSheet,
          child: Text(
            'Buka Action Sheet',
            style: TextStyle(
              color: palette.onAccent,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsTab extends StatefulWidget {
  const _SettingsTab({
    required this.palette,
    required this.isDark,
    required this.onDarkModeChanged,
  });

  final AppPalette palette;
  final bool isDark;
  final ValueChanged<bool> onDarkModeChanged;

  @override
  State<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<_SettingsTab> {
  bool _checkingFirebase = false;
  FirebaseConnectionReport? _connectionReport;

  Future<void> _testFirebaseConnection() async {
    setState(() => _checkingFirebase = true);
    final report = await FirebaseBootstrap.verifyConnection();
    if (!mounted) return;
    setState(() {
      _checkingFirebase = false;
      _connectionReport = report;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final report = _connectionReport;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120,
      ),
      children: [
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          header: Text(
            'TAMPILAN',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          children: [
            MergeSemantics(
              child: GlassListTile(
                title: Text(
                  'Mode Gelap',
                  style: TextStyle(color: palette.textPrimary),
                ),
                subtitle: Text(
                  'Menyesuaikan LiquidGlassSettings iOS 27 (terang/gelap)',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13,
                  ),
                ),
                trailing: GlassSwitch(
                  value: widget.isDark,
                  onChanged: widget.onDarkModeChanged,
                  activeColor: palette.accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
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
                  Icon(
                    report?.isReachable == true
                        ? CupertinoIcons.checkmark_seal_fill
                        : CupertinoIcons.cloud,
                    size: 18,
                    color: palette.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Status Koneksi Firebase',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                report?.summary ??
                    (FirebaseBootstrap.isInitialized
                        ? 'Firebase terinisialisasi (${FirebaseBootstrap.projectId}).'
                        : 'Firebase belum terhubung. Jalankan flutterfire configure.'),
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (report?.details != null) ...[
                const SizedBox(height: 4),
                Text(
                  report!.details!,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: AppSpace.sm),
              SizedBox(
                width: double.infinity,
                child: CupertinoButton(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  onPressed: _checkingFirebase ? null : _testFirebaseConnection,
                  child: _checkingFirebase
                      ? CupertinoActivityIndicator(color: palette.onAccent)
                      : Text(
                          'Uji Koneksi Firebase',
                          style: TextStyle(
                            color: palette.onAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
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
                'Struktur Template',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '• lib/main.dart — Inisialisasi Firebase & LiquidGlassWidgets\n'
                '• lib/core/config/firebase_bootstrap.dart — Bootstrap & Uji Koneksi\n'
                '• firestore.rules & storage.rules — Keamanan multi-role\n'
                '• lib/screens/home_shell.dart — GlassScaffold & 3 tab utama',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 13,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
