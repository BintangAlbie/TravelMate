import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/destination_model.dart';
import '../../../shared/widgets/app_modal_sheet.dart';
import '../../../shared/widgets/destination_form_sheet.dart';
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
    showDestinationFormSheet(
      context: context,
      categories: provider.categories,
      editing: editing,
      isAdmin: true,
      submitLabel: editing == null ? 'Simpan Destinasi' : 'Perbarui Destinasi',
      onSubmit: (data) async {
        if (editing == null) {
          await provider.createDestination(
            categoryId: data.categoryId,
            name: data.name,
            description: data.description,
            address: data.address,
            latitude: data.latitude,
            longitude: data.longitude,
            ticketPrice: data.ticketPrice,
            openingHours: data.openingHours,
            imageUrls: data.imageUrls,
            facilities: data.facilities,
            status: data.status,
          );
        } else {
          await provider.updateDestination(
            id: editing.id,
            categoryId: data.categoryId,
            name: data.name,
            description: data.description,
            address: data.address,
            latitude: data.latitude,
            longitude: data.longitude,
            ticketPrice: data.ticketPrice,
            openingHours: data.openingHours,
            imageUrls: data.imageUrls,
            facilities: data.facilities,
            status: data.status,
          );
        }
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
