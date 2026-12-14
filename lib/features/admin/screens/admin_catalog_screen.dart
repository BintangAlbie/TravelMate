import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/destination_model.dart';
import '../../../data/services/geocoding_service.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../explore/providers/destination_provider.dart';

class AdminCatalogScreen extends StatefulWidget {
  const AdminCatalogScreen({super.key});

  @override
  State<AdminCatalogScreen> createState() => _AdminCatalogScreenState();
}

class _AdminCatalogScreenState extends State<AdminCatalogScreen> {
  final _geocodingService = GeocodingService();
  int _tab = 0;

  void _openCategorySheet({CategoryModel? editing}) {
    final provider = context.read<DestinationProvider>();
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final descCtrl = TextEditingController(text: editing?.description ?? '');

    showAppModalSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx).asAdmin();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppModalHeader(
              title: editing == null ? 'Tambah Kategori' : 'Edit Kategori',
            ),
            const SizedBox(height: AppSpace.sm),
            GlassTextField(
              controller: nameCtrl,
              placeholder: 'Nama kategori (mis. Pantai, Gunung, Kuliner)',
            ),
            const SizedBox(height: AppSpace.sm),
            GlassTextField(
              controller: descCtrl,
              placeholder: 'Deskripsi kategori',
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
                  final err = AppValidators.requiredText(
                    nameCtrl.text,
                    'Nama kategori',
                  );
                  if (err != null) {
                    GlassToast.show(
                      sheetCtx,
                      message: err,
                      type: GlassToastType.warning,
                    );
                    return;
                  }
                  try {
                    if (editing == null) {
                      await provider.createCategory(
                        name: nameCtrl.text,
                        description: descCtrl.text,
                      );
                    } else {
                      await provider.updateCategory(
                        id: editing.id,
                        name: nameCtrl.text,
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
                  'Simpan Kategori',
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
  }

  void _openDestinationSheet({DestinationModel? editing}) {
    final provider = context.read<DestinationProvider>();
    final categories = provider.categories;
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
    final hoursCtrl = TextEditingController(
      text: editing?.openingHours ?? '08:00 - 17:00',
    );
    final facilitiesCtrl = TextEditingController(
      text: editing?.facilities.join(', ') ?? 'Parkir, Toilet, Mushola',
    );
    final imageUrlCtrl = TextEditingController(
      text: editing?.coverImage ?? '',
    );

    var selectedCategoryId = editing?.categoryId ??
        (categories.isNotEmpty ? categories.first.id : 'umum');
    var status = editing?.status ?? DestinationStatus.published;
    var lookingUpCoord = false;

    showAppModalSheet<void>(
      context: context,
      isFullSheet: true,
      builder: (sheetCtx) {
        final palette = AppPalette.ofContext(sheetCtx).asAdmin();
        return StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppModalHeader(
                title: editing == null
                    ? 'Tambah Destinasi Wisata'
                    : 'Edit Destinasi',
              ),
              const SizedBox(height: AppSpace.sm),
              if (categories.isNotEmpty) ...[
                Text(
                  'Kategori',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final c in categories)
                      GlassToggle.button(
                        value: selectedCategoryId == c.id,
                        surfaceStyle: GlassSurfaceStyle.solid,
                        label: c.name,
                        activeColor: palette.accent,
                        onChanged: (_) =>
                            setModalState(() => selectedCategoryId = c.id),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
              ],
              GlassTextField(
                controller: nameCtrl,
                placeholder: 'Nama destinasi',
              ),
              const SizedBox(height: AppSpace.sm),
              GlassTextField(
                controller: descCtrl,
                placeholder: 'Deskripsi wisata',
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
                    color: palette.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    padding: const EdgeInsets.all(11),
                    onPressed: lookingUpCoord
                        ? null
                        : () async {
                            final q = addrCtrl.text.trim().isNotEmpty
                                ? addrCtrl.text.trim()
                                : nameCtrl.text.trim();
                            if (q.length < 3) return;
                            setModalState(() => lookingUpCoord = true);
                            try {
                              final results =
                                  await _geocodingService.searchLocation(q);
                              if (results.isNotEmpty) {
                                latCtrl.text =
                                    results.first.latitude.toStringAsFixed(5);
                                lonCtrl.text =
                                    results.first.longitude.toStringAsFixed(5);
                              }
                            } catch (_) {}
                            if (ctx.mounted) {
                              setModalState(() => lookingUpCoord = false);
                            }
                          },
                    child: lookingUpCoord
                        ? const CupertinoActivityIndicator()
                        : Icon(
                            CupertinoIcons.location_fill,
                            size: 18,
                            color: palette.accent,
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
                      placeholder: 'Latitude (-90..90)',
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
                      placeholder: 'Longitude (-180..180)',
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
                      controller: hoursCtrl,
                      placeholder: 'Jam buka',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              GlassTextField(
                controller: facilitiesCtrl,
                placeholder: 'Fasilitas (pisahkan dengan koma)',
              ),
              const SizedBox(height: AppSpace.sm),
              GlassTextField(
                controller: imageUrlCtrl,
                placeholder: 'URL foto (opsional)',
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                'Status Publikasi',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  for (final s in DestinationStatus.values)
                    GlassToggle.button(
                      value: status == s,
                      surfaceStyle: GlassSurfaceStyle.solid,
                      label: s.label,
                      activeColor: palette.accent,
                      onChanged: (_) => setModalState(() => status = s),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              SizedBox(
                width: double.infinity,
                child: CupertinoButton(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  onPressed: () async {
                    dismissKeyboard();
                    final nameErr = AppValidators.requiredText(
                      nameCtrl.text,
                      'Nama destinasi',
                    );
                    final latErr = AppValidators.latitude(latCtrl.text);
                    final lonErr = AppValidators.longitude(lonCtrl.text);
                    final priceErr = AppValidators.nonNegativeNumber(
                      priceCtrl.text,
                      'Harga tiket',
                    );
                    final err = nameErr ?? latErr ?? lonErr ?? priceErr;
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
                    final imageUrls = imageUrlCtrl.text.trim().isNotEmpty
                        ? [imageUrlCtrl.text.trim()]
                        : const <String>[];

                    try {
                      if (editing == null) {
                        await provider.createDestination(
                          categoryId: selectedCategoryId,
                          name: nameCtrl.text,
                          description: descCtrl.text,
                          address: addrCtrl.text,
                          latitude: double.parse(latCtrl.text.trim()),
                          longitude: double.parse(lonCtrl.text.trim()),
                          ticketPrice: double.parse(priceCtrl.text.trim()),
                          openingHours: hoursCtrl.text,
                          imageUrls: imageUrls,
                          facilities: facilities,
                          status: status,
                        );
                      } else {
                        await provider.updateDestination(
                          id: editing.id,
                          categoryId: selectedCategoryId,
                          name: nameCtrl.text,
                          description: descCtrl.text,
                          address: addrCtrl.text,
                          latitude: double.parse(latCtrl.text.trim()),
                          longitude: double.parse(lonCtrl.text.trim()),
                          ticketPrice: double.parse(priceCtrl.text.trim()),
                          openingHours: hoursCtrl.text,
                          imageUrls: imageUrls,
                          facilities: facilities,
                          status: status,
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
                    editing == null ? 'Simpan Destinasi' : 'Perbarui Destinasi',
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
    final palette = AppPalette.ofContext(context).asAdmin();
    final provider = context.watch<DestinationProvider>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm,
        AppSpace.md,
        120,
      ),
      children: [
        GlassSegmentedControl(
          segments: const [
            GlassSegment(label: 'Destinasi'),
            GlassSegment(label: 'Kategori'),
          ],
          selectedIndex: _tab,
          onSegmentSelected: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: AppSpace.md),
        if (_tab == 0) ...[
          CupertinoButton(
            color: palette.accent,
            borderRadius: BorderRadius.circular(AppRadius.control),
            padding: const EdgeInsets.symmetric(vertical: 12),
            onPressed: () => _openDestinationSheet(),
            child: Text(
              '+ Tambah Destinasi Baru',
              style: TextStyle(
                color: palette.onAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          if (provider.allDestinations.isEmpty)
            const EmptyStateView(
              icon: CupertinoIcons.map_pin_ellipse,
              title: 'Belum Ada Destinasi',
              message: 'Tambahkan destinasi wisata agar muncul di aplikasi User.',
            )
          else
            GlassGroupedSection(
              surfaceStyle: GlassSurfaceStyle.solid,
              header: Text(
                'DATA DESTINASI (${provider.allDestinations.length})',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              children: [
                for (final d in provider.allDestinations)
                  GlassListTile(
                    title: Text(
                      d.name,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${AppFormatters.currency(d.ticketPrice)} • ${d.status.label}',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    onTap: () => _openDestinationSheet(editing: d),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(30, 30),
                          onPressed: () {
                            final next = d.status == DestinationStatus.published
                                ? DestinationStatus.draft
                                : DestinationStatus.published;
                            provider.updateDestinationStatus(d.id, next);
                          },
                          child: StatusBadge(
                            label: d.status == DestinationStatus.published
                                ? 'Live'
                                : 'Draft',
                            backgroundColor:
                                d.status == DestinationStatus.published
                                    ? palette.success
                                    : palette.surfaceMuted,
                            foregroundColor:
                                d.status == DestinationStatus.published
                                    ? palette.onSuccess
                                    : palette.textPrimary,
                          ),
                        ),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(30, 30),
                          onPressed: () => provider.deleteDestination(d.id),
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
        ] else ...[
          CupertinoButton(
            color: palette.accent,
            borderRadius: BorderRadius.circular(AppRadius.control),
            padding: const EdgeInsets.symmetric(vertical: 12),
            onPressed: () => _openCategorySheet(),
            child: Text(
              '+ Tambah Kategori Baru',
              style: TextStyle(
                color: palette.onAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          if (provider.categories.isEmpty)
            const EmptyStateView(
              icon: CupertinoIcons.square_grid_2x2,
              title: 'Belum Ada Kategori',
              message: 'Buat kategori wisata seperti Pantai, Gunung, atau Budaya.',
            )
          else
            GlassGroupedSection(
              surfaceStyle: GlassSurfaceStyle.solid,
              header: Text(
                'DATA KATEGORI (${provider.categories.length})',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              children: [
                for (final c in provider.categories)
                  GlassListTile(
                    title: Text(
                      c.name,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      c.description.isEmpty ? 'Tanpa deskripsi' : c.description,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    onTap: () => _openCategorySheet(editing: c),
                    trailing: CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => provider.deleteCategory(c.id),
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
      ],
    );
  }
}
