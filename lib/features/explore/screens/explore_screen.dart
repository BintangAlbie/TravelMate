import 'package:flutter/cupertino.dart';
import 'package:geolocator/geolocator.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/sc3_calculator.dart';
import '../../../data/models/destination_model.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../theme/app_theme.dart';
import '../../destination/screens/destination_detail_screen.dart';
import '../providers/destination_provider.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserLocationForDistanceSort() async {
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
          message: 'Izin lokasi ditolak, jarak terdekat memakai posisi default.',
          type: GlassToastType.warning,
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      context
          .read<DestinationProvider>()
          .setUserCoordinates(pos.latitude, pos.longitude);
      GlassToast.show(
        context,
        message: 'Lokasi GPS diperbarui untuk menghitung jarak terdekat.',
        type: GlassToastType.success,
      );
    } catch (_) {}
  }

  void _openFilterSheet() {
    final provider = context.read<DestinationProvider>();
    final locCtrl = TextEditingController(text: provider.locationFilter);
    final priceCtrl = TextEditingController(
      text: provider.maxPriceFilter?.toStringAsFixed(0) ?? '',
    );

    showAppModalSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppModalHeader(title: 'Filter Destinasi'),
            const SizedBox(height: AppSpace.md),
            GlassTextField(
              controller: locCtrl,
              placeholder: 'Filter lokasi/kota (contoh: Bandung, Bali)',
            ),
            const SizedBox(height: AppSpace.sm),
            GlassTextField(
              controller: priceCtrl,
              placeholder: 'Harga tiket maksimal (Rp)',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpace.md),
            Row(
              children: [
                Expanded(
                  child: CupertinoButton(
                    color: palette.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    onPressed: () {
                      dismissKeyboard();
                      provider.resetFilters();
                      _searchController.clear();
                      Navigator.of(sheetCtx).pop();
                    },
                    child: Text(
                      'Reset',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CupertinoButton(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    onPressed: () {
                      dismissKeyboard();
                      provider.setLocationFilter(locCtrl.text);
                      final maxP = double.tryParse(priceCtrl.text.trim());
                      provider.setMaxPriceFilter(maxP);
                      Navigator.of(sheetCtx).pop();
                    },
                    child: Text(
                      'Terapkan',
                      style: TextStyle(
                        color: palette.onAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final provider = context.watch<DestinationProvider>();
    final items = provider.filteredDestinations;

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
        Row(
          children: [
            Expanded(
              child: GlassSearchBar(
                controller: _searchController,
                surfaceStyle: GlassSurfaceStyle.solid,
                placeholder: 'Cari wisata, pantai, gunung...',
                onChanged: provider.setSearchQuery,
              ),
            ),
            const SizedBox(width: 8),
            CupertinoButton(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.control),
              padding: const EdgeInsets.all(11),
              onPressed: _openFilterSheet,
              child: Icon(
                CupertinoIcons.slider_horizontal_3,
                color: palette.textPrimary,
                size: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        // Filter Kategori Horizontal
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GlassToggle.button(
                  value: provider.selectedCategoryId == null,
                  surfaceStyle: GlassSurfaceStyle.solid,
                  label: 'Semua',
                  activeColor: palette.accent,
                  onChanged: (_) => provider.setCategoryFilter(null),
                ),
              ),
              for (final cat in provider.categories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GlassToggle.button(
                    value: provider.selectedCategoryId == cat.id,
                    surfaceStyle: GlassSurfaceStyle.solid,
                    label: cat.name,
                    activeColor: palette.accent,
                    onChanged: (_) => provider.setCategoryFilter(cat.id),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        // Sorting SC3 #11
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final mode in DestinationSortMode.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GlassToggle.button(
                    value: provider.sortMode == mode,
                    surfaceStyle: GlassSurfaceStyle.solid,
                    label: mode.label,
                    activeColor: palette.accent,
                    onChanged: (_) {
                      provider.setSortMode(mode);
                      if (mode == DestinationSortMode.nearestDistance &&
                          provider.userLat == null) {
                        _fetchUserLocationForDistanceSort();
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        if (provider.loading)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: LoadingStateView(message: 'Memuat destinasi wisata...'),
          )
        else if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: EmptyStateView(
              icon: CupertinoIcons.compass,
              title: 'Belum Ada Destinasi',
              message:
                  'Belum ada destinasi yang cocok dengan pencarian atau filter yang dipilih.',
              actionLabel: 'Reset Filter',
              onAction: () {
                provider.resetFilters();
                _searchController.clear();
              },
            ),
          )
        else
          for (final dest in items)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.sm),
              child: _DestinationListCard(
                destination: dest,
                categoryName: provider.categoryNameOf(dest.categoryId),
                isFavorite: provider.isFavorite(dest.id),
                distanceKm: provider.userLat != null && provider.userLon != null
                    ? Sc3Calculator.calculateHaversineDistanceKm(
                        startLat: provider.userLat!,
                        startLon: provider.userLon!,
                        endLat: dest.latitude,
                        endLon: dest.longitude,
                      )
                    : null,
                onToggleFavorite: () => provider.toggleFavorite(dest.id),
                onTap: () {
                  Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) =>
                          DestinationDetailScreen(destination: dest),
                    ),
                  );
                },
              ),
            ),
      ],
    );
  }
}

class _DestinationListCard extends StatelessWidget {
  const _DestinationListCard({
    required this.destination,
    required this.categoryName,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onTap,
    this.distanceKm,
  });

  final DestinationModel destination;
  final String categoryName;
  final bool isFavorite;
  final double? distanceKm;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: palette.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: destination.coverImage != null
                  ? Image.network(
                      destination.coverImage!,
                      width: 76,
                      height: 76,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 76,
                        height: 76,
                        color: palette.surfaceMuted,
                        child: Icon(
                          CupertinoIcons.photo,
                          color: palette.textSecondary,
                        ),
                      ),
                    )
                  : Container(
                      width: 76,
                      height: 76,
                      color: palette.surfaceMuted,
                      child: Icon(
                        CupertinoIcons.map_pin_ellipse,
                        color: palette.accent,
                      ),
                    ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          destination.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(32, 32),
                        onPressed: onToggleFavorite,
                        child: Icon(
                          isFavorite
                              ? CupertinoIcons.heart_fill
                              : CupertinoIcons.heart,
                          size: 20,
                          color:
                              isFavorite ? palette.danger : palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '$categoryName • ${destination.address}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: palette.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        destination.ticketPrice == 0
                            ? 'Gratis'
                            : AppFormatters.currency(destination.ticketPrice),
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        CupertinoIcons.star_fill,
                        size: 13,
                        color: palette.warning,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        destination.rating.toStringAsFixed(1),
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (distanceKm != null) ...[
                        const Spacer(),
                        Text(
                          AppFormatters.distanceKm(distanceKm!),
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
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
