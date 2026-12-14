/// Validasi input form TravelMate (sisi klien sebagai lapis pertama sebelum Firestore Rules).
abstract final class AppValidators {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? requiredText(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel wajib diisi.';
    }
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email wajib diisi.';
    if (!_emailPattern.hasMatch(trimmed)) return 'Format email tidak valid.';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password wajib diisi.';
    if (value.length < 6) return 'Password minimal 6 karakter.';
    return null;
  }

  static String? nonNegativeNumber(String? value, String fieldLabel) {
    final parsed = double.tryParse((value ?? '').replaceAll(',', '.').trim());
    if (parsed == null) return '$fieldLabel harus berupa angka.';
    if (parsed < 0) return '$fieldLabel tidak boleh negatif.';
    return null;
  }

  static String? positiveNumber(String? value, String fieldLabel) {
    final parsed = double.tryParse((value ?? '').replaceAll(',', '.').trim());
    if (parsed == null) return '$fieldLabel harus berupa angka.';
    if (parsed <= 0) return '$fieldLabel harus lebih besar dari 0.';
    return null;
  }

  static String? positiveInt(String? value, String fieldLabel) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null) return '$fieldLabel harus berupa bilangan bulat.';
    if (parsed <= 0) return '$fieldLabel harus minimal 1.';
    return null;
  }

  static String? latitude(String? value) {
    final parsed = double.tryParse((value ?? '').replaceAll(',', '.').trim());
    if (parsed == null) return 'Latitude harus berupa angka.';
    if (parsed < -90 || parsed > 90) return 'Latitude harus antara -90 dan 90.';
    return null;
  }

  static String? longitude(String? value) {
    final parsed = double.tryParse((value ?? '').replaceAll(',', '.').trim());
    if (parsed == null) return 'Longitude harus berupa angka.';
    if (parsed < -180 || parsed > 180) {
      return 'Longitude harus antara -180 dan 180.';
    }
    return null;
  }

  static String? dateRange(DateTime start, DateTime end) {
    if (end.isBefore(start)) {
      return 'Tanggal selesai tidak boleh sebelum tanggal mulai.';
    }
    return null;
  }
}
