/// Metode pembayaran resmi untuk Top-Up Saldo TravelMate.
enum TopUpPaymentMethod {
  qris(
    value: 'qris',
    label: 'QRIS',
    accountTitle: 'TravelMate Official (QRIS)',
    accountNumber: 'ID1026000012345',
    accountHolder: 'PT TravelMate Indonesia',
    isQris: true,
  ),
  bca(
    value: 'bca',
    label: 'Bank BCA',
    accountTitle: 'Transfer Virtual / Rekening BCA',
    accountNumber: '1234567890',
    accountHolder: 'PT TravelMate Indonesia',
    isQris: false,
  ),
  bri(
    value: 'bri',
    label: 'Bank BRI',
    accountTitle: 'Transfer Rekening BRI',
    accountNumber: '001201009876504',
    accountHolder: 'PT TravelMate Indonesia',
    isQris: false,
  ),
  mandiri(
    value: 'mandiri',
    label: 'Bank Mandiri',
    accountTitle: 'Transfer Rekening Mandiri',
    accountNumber: '1300012345678',
    accountHolder: 'PT TravelMate Indonesia',
    isQris: false,
  ),
  bni(
    value: 'bni',
    label: 'Bank BNI',
    accountTitle: 'Transfer Rekening BNI',
    accountNumber: '0987654321',
    accountHolder: 'PT TravelMate Indonesia',
    isQris: false,
  );

  const TopUpPaymentMethod({
    required this.value,
    required this.label,
    required this.accountTitle,
    required this.accountNumber,
    required this.accountHolder,
    required this.isQris,
  });

  final String value;
  final String label;
  final String accountTitle;
  final String accountNumber;
  final String accountHolder;
  final bool isQris;

  static TopUpPaymentMethod fromValue(String? raw) {
    return TopUpPaymentMethod.values.firstWhere(
      (m) => m.value == raw,
      orElse: () => TopUpPaymentMethod.qris,
    );
  }
}

/// Status verifikasi pengajuan top-up saldo oleh Admin.
enum TopUpStatus {
  pending('pending', 'Menunggu ACC'),
  approved('approved', 'Disetujui'),
  rejected('rejected', 'Ditolak');

  const TopUpStatus(this.value, this.label);

  final String value;
  final String label;

  static TopUpStatus fromValue(String? raw) {
    return TopUpStatus.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => TopUpStatus.pending,
    );
  }
}
