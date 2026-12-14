/// Role resmi yang diizinkan oleh sistem TravelMate (3 Role).
abstract final class UserRole {
  static const String user = 'user';
  static const String mitra = 'mitra';
  static const String admin = 'admin';

  static const Set<String> validRoles = {user, mitra, admin};

  static bool isValid(String? role) => role != null && validRoles.contains(role);
}

/// Status verifikasi akun Mitra / Pengelola Destinasi oleh Admin.
enum MitraVerificationStatus {
  pending('pending', 'Menunggu Verifikasi Admin'),
  approved('approved', 'Terverifikasi'),
  rejected('rejected', 'Ditolak');

  const MitraVerificationStatus(this.value, this.label);

  final String value;
  final String label;

  static MitraVerificationStatus fromValue(String? raw) {
    return MitraVerificationStatus.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => MitraVerificationStatus.pending,
    );
  }
}

/// Status tiket pendaftaran / booking online wisata.
enum BookingStatus {
  confirmed('confirmed', 'Terdaftar'),
  checkedIn('checked_in', 'Sudah Hadir'),
  cancelled('cancelled', 'Dibatalkan');

  const BookingStatus(this.value, this.label);

  final String value;
  final String label;

  static BookingStatus fromValue(String? raw) {
    return BookingStatus.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => BookingStatus.confirmed,
    );
  }
}

/// Status pengajuan pencairan saldo (withdraw) oleh Mitra.
enum WithdrawStatus {
  pending('pending', 'Menunggu ACC'),
  approved('approved', 'Dicairkan'),
  rejected('rejected', 'Ditolak');

  const WithdrawStatus(this.value, this.label);

  final String value;
  final String label;

  static WithdrawStatus fromValue(String? raw) {
    return WithdrawStatus.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => WithdrawStatus.pending,
    );
  }
}

/// Status siklus perjalanan pada koleksi `trips`.
enum TripStatus {
  draft('draft', 'Draft'),
  planned('planned', 'Direncanakan'),
  ongoing('ongoing', 'Berlangsung'),
  completed('completed', 'Selesai'),
  cancelled('cancelled', 'Dibatalkan');

  const TripStatus(this.value, this.label);

  final String value;
  final String label;

  static TripStatus fromValue(String? raw) {
    return TripStatus.values.firstWhere(
      (item) => item.value == raw,
      orElse: () => TripStatus.draft,
    );
  }
}

/// Status publikasi destinasi wisata pada koleksi `destinations`.
enum DestinationStatus {
  published('published', 'Dipublikasikan'),
  draft('draft', 'Draft'),
  archived('archived', 'Diarsipkan');

  const DestinationStatus(this.value, this.label);

  final String value;
  final String label;

  static DestinationStatus fromValue(String? raw) {
    return DestinationStatus.values.firstWhere(
      (item) => item.value == raw,
      orElse: () => DestinationStatus.draft,
    );
  }
}

/// 6 kategori anggaran dan pengeluaran resmi TravelMate.
enum BudgetCategory {
  transportasi('transportasi', 'Transportasi'),
  penginapan('penginapan', 'Penginapan'),
  tiketWisata('tiket_wisata', 'Tiket Wisata'),
  makanan('makanan', 'Makanan'),
  belanja('belanja', 'Belanja'),
  biayaTambahan('biaya_tambahan', 'Biaya Tambahan');

  const BudgetCategory(this.value, this.label);

  final String value;
  final String label;

  static BudgetCategory fromValue(String? raw) {
    return BudgetCategory.values.firstWhere(
      (item) => item.value == raw,
      orElse: () => BudgetCategory.biayaTambahan,
    );
  }
}

/// Konstanta umum aplikasi & nilai awal perhitungan SC3.
abstract final class AppConstants {
  static const String appName = 'TravelMate';
  static const String nominatimUserAgent =
      'TravelMate/1.0 (mobile-app)';
  static const double defaultTransportRatePerKm = 3500;
  static const double defaultAverageSpeedKmh = 50;
  static const double budgetWarningThreshold = 0.80;
}
