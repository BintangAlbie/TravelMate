import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/validators.dart';
import '../../data/models/category_model.dart';
import '../../data/models/destination_model.dart';
import '../../features/maps/screens/map_location_picker_screen.dart';
import '../../theme/app_theme.dart';
import 'app_modal_sheet.dart';
import 'destination_image.dart';

/// Payload hasil pengisian form daftar / edit tempat wisata.
class DestinationFormData {
  const DestinationFormData({
    required this.categoryId,
    required this.name,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.ticketPrice,
    required this.openingHours,
    required this.dailyQuota,
    required this.imageUrls,
    required this.facilities,
    required this.status,
  });

  final String categoryId;
  final String name;
  final String description;
  final String address;
  final double latitude;
  final double longitude;
  final double ticketPrice;
  final String openingHours;
  final int dailyQuota;
  final List<String> imageUrls;
  final List<String> facilities;
  final DestinationStatus status;
}

/// Membuka modal daftar / edit tempat wisata terpadu (Admin & Mitra):
/// - Foto langsung dari Galeri atau Kamera (tanpa input URL).
/// - Alamat & koordinat dipilih lewat peta interaktif (alamat terisi otomatis).
/// - Jam operasional dipilih lewat pemilih jam sistem (tidak diketik).
/// - Seluruh kolom harga, kuota, fasilitas, dan lokasi kosong saat daftar baru.
Future<void> showDestinationFormSheet({
  required BuildContext context,
  required List<CategoryModel> categories,
  required Future<void> Function(DestinationFormData data) onSubmit,
  DestinationModel? editing,
  bool isAdmin = false,
  String? subtitle,
  String? submitLabel,
}) {
  return showAppModalSheet<void>(
    context: context,
    isFullSheet: true,
    builder: (sheetCtx) => _DestinationFormBody(
      categories: categories,
      editing: editing,
      isAdmin: isAdmin,
      subtitle: subtitle,
      submitLabel: submitLabel,
      onSubmit: onSubmit,
    ),
  );
}

class _DestinationFormBody extends StatefulWidget {
  const _DestinationFormBody({
    required this.categories,
    required this.onSubmit,
    this.editing,
    this.isAdmin = false,
    this.subtitle,
    this.submitLabel,
  });

  final List<CategoryModel> categories;
  final Future<void> Function(DestinationFormData data) onSubmit;
  final DestinationModel? editing;
  final bool isAdmin;
  final String? subtitle;
  final String? submitLabel;

  @override
  State<_DestinationFormBody> createState() => _DestinationFormBodyState();
}

class _DestinationFormBodyState extends State<_DestinationFormBody> {
  final _picker = ImagePicker();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _addrCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _quotaCtrl;
  late final TextEditingController _facilitiesCtrl;

  late String _selectedCategoryId;
  late DestinationStatus _status;

  double? _latitude;
  double? _longitude;
  DateTime? _openTime;
  DateTime? _closeTime;

  Uint8List? _pickedPhotoBytes;
  String? _existingPhotoSource;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _addrCtrl = TextEditingController(text: e?.address ?? '');
    _priceCtrl = TextEditingController(
      text: e != null ? e.ticketPrice.toStringAsFixed(0) : '',
    );
    _quotaCtrl = TextEditingController(
      text: e != null ? '${e.dailyQuota}' : '',
    );
    _facilitiesCtrl = TextEditingController(
      text: e != null ? e.facilities.join(', ') : '',
    );

    _selectedCategoryId = e?.categoryId ??
        (widget.categories.isNotEmpty ? widget.categories.first.id : 'umum');
    _status = e?.status ??
        (widget.isAdmin
            ? DestinationStatus.published
            : DestinationStatus.draft);

    if (e != null) {
      _latitude = e.latitude;
      _longitude = e.longitude;
      _existingPhotoSource = e.coverImage;
      final parsed = _parseOpeningHours(e.openingHours);
      _openTime = parsed.$1;
      _closeTime = parsed.$2;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _addrCtrl.dispose();
    _priceCtrl.dispose();
    _quotaCtrl.dispose();
    _facilitiesCtrl.dispose();
    super.dispose();
  }

  (DateTime?, DateTime?) _parseOpeningHours(String raw) {
    final matches = RegExp(r'(\d{1,2})[:.](\d{2})').allMatches(raw).toList();
    if (matches.isEmpty) return (null, null);

    DateTime? toTime(RegExpMatch m) {
      final h = int.tryParse(m.group(1) ?? '');
      final min = int.tryParse(m.group(2) ?? '');
      if (h == null || min == null || h < 0 || h > 23 || min < 0 || min > 59) {
        return null;
      }
      return DateTime(2026, 1, 1, h, min);
    }

    final start = toTime(matches.first);
    final end = matches.length >= 2 ? toTime(matches[1]) : null;
    return (start, end);
  }

  String _formatTime(DateTime t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _pickLocationFromMap() async {
    dismissKeyboard();
    final picked = await Navigator.of(context, rootNavigator: true)
        .push<PickedMapLocation>(
      CupertinoPageRoute<PickedMapLocation>(
        builder: (_) => MapLocationPickerScreen(
          initialLatitude: _latitude,
          initialLongitude: _longitude,
          initialAddress: _addrCtrl.text.trim(),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _latitude = picked.latitude;
      _longitude = picked.longitude;
      _addrCtrl.text = picked.address;
    });
  }

  Future<void> _pickTime({required bool isOpen}) async {
    dismissKeyboard();
    final palette = AppPalette.ofContext(context);
    final initial = isOpen
        ? (_openTime ?? DateTime(2026, 1, 1, 8, 0))
        : (_closeTime ?? DateTime(2026, 1, 1, 17, 0));

    final picked = await showGlassDatePicker(
      context: context,
      initialDateTime: initial,
      mode: GlassDatePickerMode.time,
      style: GlassDatePickerStyle.wheel,
      use24hFormat: true,
      minuteInterval: 1,
      title: isOpen ? 'Pilih Jam Buka' : 'Pilih Jam Tutup',
      tintColor: palette.accent,
      surfaceStyle: GlassSurfaceStyle.solid,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isOpen) {
        _openTime = DateTime(2026, 1, 1, picked.hour, picked.minute);
      } else {
        _closeTime = DateTime(2026, 1, 1, picked.hour, picked.minute);
      }
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    dismissKeyboard();
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 720,
        imageQuality: 55,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 550 * 1024) {
        GlassToast.show(
          context,
          message: 'Ukuran foto terlalu besar. Coba ambil ulang foto yang lebih ringan.',
          type: GlassToastType.warning,
        );
        return;
      }
      setState(() {
        _pickedPhotoBytes = bytes;
        _existingPhotoSource = null;
      });
    } catch (_) {
      if (!mounted) return;
      GlassToast.show(
        context,
        message: 'Tidak dapat membuka kamera atau galeri foto.',
        type: GlassToastType.error,
      );
    }
  }

  Future<void> _handleSave() async {
    if (_saving) return;
    dismissKeyboard();

    final nameErr = AppValidators.requiredText(_nameCtrl.text, 'Nama tempat');
    if (nameErr != null) {
      GlassToast.show(context, message: nameErr, type: GlassToastType.warning);
      return;
    }

    if (_latitude == null || _longitude == null) {
      GlassToast.show(
        context,
        message: 'Silakan pilih titik lokasi tempat wisata di peta terlebih dahulu.',
        type: GlassToastType.warning,
      );
      return;
    }

    final addrErr = AppValidators.requiredText(_addrCtrl.text, 'Alamat lengkap');
    if (addrErr != null) {
      GlassToast.show(context, message: addrErr, type: GlassToastType.warning);
      return;
    }

    final priceErr = AppValidators.nonNegativeNumber(
      _priceCtrl.text,
      'Harga tiket',
    );
    if (priceErr != null) {
      GlassToast.show(context, message: priceErr, type: GlassToastType.warning);
      return;
    }

    if (_openTime == null || _closeTime == null) {
      GlassToast.show(
        context,
        message: 'Silakan pilih jam buka dan jam tutup operasional.',
        type: GlassToastType.warning,
      );
      return;
    }

    final facilities = _facilitiesCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final List<String> imageUrls;
    if (_pickedPhotoBytes != null) {
      imageUrls = [encodeImageBytesToDataUri(_pickedPhotoBytes!)];
    } else if (_existingPhotoSource != null &&
        _existingPhotoSource!.trim().isNotEmpty) {
      imageUrls = [_existingPhotoSource!.trim()];
    } else {
      imageUrls = const <String>[];
    }

    final parsedQuota = int.tryParse(_quotaCtrl.text.trim());
    final quota = (parsedQuota != null && parsedQuota > 0) ? parsedQuota : 100;
    final openingHours =
        '${_formatTime(_openTime!)} - ${_formatTime(_closeTime!)}';

    setState(() => _saving = true);
    try {
      await widget.onSubmit(
        DestinationFormData(
          categoryId: _selectedCategoryId,
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          address: _addrCtrl.text.trim(),
          latitude: _latitude!,
          longitude: _longitude!,
          ticketPrice: double.parse(_priceCtrl.text.trim()),
          openingHours: openingHours,
          dailyQuota: quota,
          imageUrls: imageUrls,
          facilities: facilities,
          status: _status,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      GlassToast.show(context, message: e.message, type: GlassToastType.error);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      GlassToast.show(
        context,
        message: 'Gagal menyimpan data tempat wisata.',
        type: GlassToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final editing = widget.editing;
    final hasPhoto = _pickedPhotoBytes != null ||
        (_existingPhotoSource != null && _existingPhotoSource!.isNotEmpty);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppModalHeader(
          title: editing == null
              ? (widget.isAdmin
                  ? 'Tambah Destinasi Wisata'
                  : 'Daftarkan Tempat Wisata Baru')
              : 'Edit Tempat Wisata',
        ),
        if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            widget.subtitle!,
            style: TextStyle(color: palette.textSecondary, fontSize: 12),
          ),
        ],
        const SizedBox(height: AppSpace.sm),

        // Kategori
        if (widget.categories.isNotEmpty) ...[
          _FieldLabel(palette: palette, text: 'Kategori'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final c in widget.categories)
                GlassToggle.button(
                  value: _selectedCategoryId == c.id,
                  surfaceStyle: GlassSurfaceStyle.solid,
                  label: c.name,
                  activeColor: palette.accent,
                  onChanged: (_) =>
                      setState(() => _selectedCategoryId = c.id),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
        ],

        // Nama & Deskripsi
        GlassTextField(
          controller: _nameCtrl,
          placeholder: 'Nama tempat wisata (mis. Curug Cikaso)',
        ),
        const SizedBox(height: AppSpace.sm),
        GlassTextField(
          controller: _descCtrl,
          placeholder: 'Deskripsi tempat wisata',
          maxLines: 3,
        ),
        const SizedBox(height: AppSpace.md),

        // Lokasi & Alamat via Peta Interaktif
        _FieldLabel(palette: palette, text: 'Lokasi & Alamat'),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: CupertinoButton(
            color: palette.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.control),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onPressed: _pickLocationFromMap,
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.map_pin_ellipse,
                  size: 18,
                  color: palette.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _latitude != null && _longitude != null
                        ? 'Ubah Titik di Peta (${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)})'
                        : 'Pilih Titik Lokasi di Peta',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 16,
                  color: palette.textSecondary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        GlassTextField(
          controller: _addrCtrl,
          placeholder: 'Alamat lengkap (terisi otomatis dari peta)',
          maxLines: 2,
        ),
        const SizedBox(height: AppSpace.md),

        // Harga Tiket (& Kuota untuk Mitra) — kosong secara default
        _FieldLabel(
          palette: palette,
          text: widget.isAdmin ? 'Harga Tiket' : 'Harga Tiket & Kuota',
        ),
        const SizedBox(height: 6),
        if (widget.isAdmin)
          GlassTextField(
            controller: _priceCtrl,
            placeholder: 'Harga tiket masuk (Rp)',
            keyboardType: TextInputType.number,
          )
        else
          Row(
            children: [
              Expanded(
                child: GlassTextField(
                  controller: _priceCtrl,
                  placeholder: 'Harga tiket (Rp)',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GlassTextField(
                  controller: _quotaCtrl,
                  placeholder: 'Kuota/hari (opsional)',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
        const SizedBox(height: AppSpace.md),

        // Jam Operasional via Time Picker Sistem (tidak diketik)
        _FieldLabel(palette: palette, text: 'Jam Operasional'),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _TimePickerTile(
                palette: palette,
                label: 'Jam Buka',
                value: _openTime != null ? _formatTime(_openTime!) : null,
                onTap: () => _pickTime(isOpen: true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TimePickerTile(
                palette: palette,
                label: 'Jam Tutup',
                value: _closeTime != null ? _formatTime(_closeTime!) : null,
                onTap: () => _pickTime(isOpen: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),

        // Fasilitas (kosong secara default)
        GlassTextField(
          controller: _facilitiesCtrl,
          placeholder: 'Fasilitas (opsional, pisahkan dengan koma)',
        ),
        const SizedBox(height: AppSpace.md),

        // Foto Tempat Wisata dari Galeri / Kamera (tanpa URL)
        _FieldLabel(palette: palette, text: 'Foto Tempat Wisata'),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: CupertinoButton(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding: const EdgeInsets.symmetric(vertical: 11),
                onPressed: () => _pickPhoto(ImageSource.gallery),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      CupertinoIcons.photo,
                      size: 16,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Pilih Galeri',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CupertinoButton(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.control),
                padding: const EdgeInsets.symmetric(vertical: 11),
                onPressed: () => _pickPhoto(ImageSource.camera),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      CupertinoIcons.camera,
                      size: 16,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Foto Kamera',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (hasPhoto) ...[
          const SizedBox(height: 10),
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.control),
                child: _pickedPhotoBytes != null
                    ? Image.memory(
                        _pickedPhotoBytes!,
                        height: 170,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : DestinationImage(
                        source: _existingPhotoSource,
                        height: 170,
                        width: double.infinity,
                        fallback: Container(
                          height: 170,
                          color: palette.surfaceMuted,
                          alignment: Alignment.center,
                          child: Icon(
                            CupertinoIcons.photo,
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: CupertinoButton(
                  padding: const EdgeInsets.all(6),
                  minimumSize: const Size(30, 30),
                  color: palette.surface.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                  onPressed: () => setState(() {
                    _pickedPhotoBytes = null;
                    _existingPhotoSource = null;
                  }),
                  child: Icon(
                    CupertinoIcons.trash,
                    size: 16,
                    color: palette.danger,
                  ),
                ),
              ),
            ],
          ),
        ],

        // Status Publikasi (khusus Admin)
        if (widget.isAdmin) ...[
          const SizedBox(height: AppSpace.md),
          _FieldLabel(palette: palette, text: 'Status Publikasi'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (final s in DestinationStatus.values)
                GlassToggle.button(
                  value: _status == s,
                  surfaceStyle: GlassSurfaceStyle.solid,
                  label: s.label,
                  activeColor: palette.accent,
                  onChanged: (_) => setState(() => _status = s),
                ),
            ],
          ),
        ],

        const SizedBox(height: AppSpace.lg),
        SizedBox(
          width: double.infinity,
          child: CupertinoButton(
            color: palette.accent,
            borderRadius: BorderRadius.circular(AppRadius.control),
            padding: const EdgeInsets.symmetric(vertical: 14),
            onPressed: _saving ? null : _handleSave,
            child: _saving
                ? CupertinoActivityIndicator(color: palette.onAccent)
                : Text(
                    widget.submitLabel ??
                        (editing == null ? 'Simpan Destinasi' : 'Perbarui'),
                    style: TextStyle(
                      color: palette.onAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.palette, required this.text});

  final AppPalette palette;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: palette.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _TimePickerTile extends StatelessWidget {
  const _TimePickerTile({
    required this.palette,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final AppPalette palette;
  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasVal = value != null;
    return CupertinoButton(
      color: palette.surfaceMuted,
      borderRadius: BorderRadius.circular(AppRadius.control),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      onPressed: onTap,
      child: Row(
        children: [
          Icon(
            CupertinoIcons.clock,
            size: 16,
            color: hasVal ? palette.accent : palette.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 11,
                  ),
                ),
                Text(
                  value ?? 'Pilih jam',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: hasVal ? palette.textPrimary : palette.textSecondary,
                    fontSize: 14,
                    fontWeight: hasVal ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
