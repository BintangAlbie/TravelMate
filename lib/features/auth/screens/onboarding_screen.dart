import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../../theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _pageIndex = 0;

  static const _slides = [
    (
      icon: CupertinoIcons.compass_fill,
      kicker: 'JELAJAH & REKOMENDASI',
      title: 'Temukan destinasi sesuai anggaranmu.',
      body:
          'Cari tempat wisata, saring kategori dan harga, simpan favorit, dan dapatkan rekomendasi tiket termurah secara otomatis.',
    ),
    (
      icon: CupertinoIcons.chart_pie_fill,
      kicker: 'ITINERARY & ANGGARAN',
      title: 'Susun jadwal dan kendalikan biaya nyata.',
      body:
          'Atur urutan kunjungan, hitung estimasi transportasi, penginapan, tiket, biaya per orang, hingga peringatan anggaran hampir habis.',
    ),
    (
      icon: CupertinoIcons.map_fill,
      kicker: 'PETA, RUTE & CUACA LANGSUNG',
      title: 'Peta rute perjalanan dan prakiraan cuaca terkini.',
      body:
          'Pantau jarak tempuh, estimasi waktu perjalanan, prakiraan cuaca harian, hingga simpan laporan perjalanan ke PDF.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_pageIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final isLast = _pageIndex == _slides.length - 1;

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 24,
                height: 24,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 24,
                  height: 24,
                  color: palette.accent,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text('TravelMate'),
          ],
        ),
        actions: [
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            onPressed: widget.onFinished,
            child: Text(
              'Lewati',
              style: TextStyle(
                color: palette.accent,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _pageIndex = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                      vertical: AppSpace.xl,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (index == 0)
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: palette.accent.withValues(alpha: 0.2),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                'assets/icon/app_icon.png',
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  color: palette.accent,
                                  child: Icon(
                                    slide.icon,
                                    size: 30,
                                    color: palette.onAccent,
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: palette.accent,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              slide.icon,
                              size: 30,
                              color: palette.onAccent,
                            ),
                          ),
                        const SizedBox(height: AppSpace.lg),
                        Text(
                          slide.kicker,
                          style: TextStyle(
                            color: palette.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: AppSpace.xs),
                        Text(
                          slide.title,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        Text(
                          slide.body,
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.sm,
                AppSpace.lg,
                AppSpace.lg,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _slides.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _pageIndex == index ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _pageIndex == index
                              ? palette.accent
                              : palette.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      onPressed: _next,
                      child: Text(
                        isLast ? 'Mulai Sekarang' : 'Lanjut',
                        style: TextStyle(
                          color: palette.onAccent,
                          fontSize: 16,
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
      ),
    );
  }
}
