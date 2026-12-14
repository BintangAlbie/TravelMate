import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Generator resmi Laporan Project UAS TravelMate (format A4 PDF).
///
/// Cara menjalankan / memperbarui setelah mengisi Nama & NIM:
///   dart run tool/generate_uas_report_pdf.dart
Future<void> main() async {
  const namaMahasiswa = '........................................................';
  const nimMahasiswa = '........................................................';
  const kelasMahasiswa = 'Semester 3';
  const programStudi = 'Teknik Informatika / Sistem Informasi';

  final doc = pw.Document(
    title: 'Laporan Project UAS — TravelMate',
    author: 'TravelMate UAS Semester 3',
  );

  final teal = PdfColor.fromHex('#0F766E');
  final blue = PdfColor.fromHex('#1E40AF');
  final amber = PdfColor.fromHex('#B45309');
  final ink = PdfColor.fromHex('#14171A');
  final muted = PdfColor.fromHex('#525B66');
  final border = PdfColor.fromHex('#DCE0E5');
  final surface = PdfColor.fromHex('#F5F5F2');

  pw.Widget h1(String text) => pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 10),
        padding: const pw.EdgeInsets.only(bottom: 5),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: teal, width: 1.8)),
        ),
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
            color: teal,
          ),
        ),
      );

  pw.Widget h2(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 12, bottom: 5),
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 11.5,
            fontWeight: pw.FontWeight.bold,
            color: ink,
          ),
        ),
      );

  pw.Widget body(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Text(
          text,
          textAlign: pw.TextAlign.justify,
          style: pw.TextStyle(fontSize: 9.8, lineSpacing: 3.2, color: ink),
        ),
      );

  pw.Widget bullets(List<String> items) => pw.Padding(
        padding: const pw.EdgeInsets.only(left: 10, bottom: 8),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            for (final item in items)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 3),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '-  ',
                      style: pw.TextStyle(
                        fontSize: 9.8,
                        fontWeight: pw.FontWeight.bold,
                        color: teal,
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Text(
                        item,
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          lineSpacing: 2.6,
                          color: ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );

  pw.Widget callout(String title, String content, {PdfColor? accent}) {
    final c = accent ?? teal;
    return pw.Container(
      margin: const pw.EdgeInsets.symmetric(vertical: 8),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: surface,
        border: pw.Border(left: pw.BorderSide(color: c, width: 3.5)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 9.8,
              fontWeight: pw.FontWeight.bold,
              color: c,
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            content,
            style: pw.TextStyle(fontSize: 9.2, lineSpacing: 2.6, color: ink),
          ),
        ],
      ),
    );
  }

  pw.Widget sc3Box({
    required String title,
    required String formula,
    required String concept,
    required String manual,
    required String location,
    bool includeScreenshotSlot = false,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      padding: const pw.EdgeInsets.all(9),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: border, width: 0.9),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 10.2,
                    fontWeight: pw.FontWeight.bold,
                    color: teal,
                  ),
                ),
              ),
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: pw.BoxDecoration(
                  color: teal,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(99)),
                ),
                child: pw.Text(
                  'UNIT TEST PASS',
                  style: pw.TextStyle(
                    fontSize: 7.2,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: pw.BoxDecoration(
              color: surface,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Text(
              'Rumus: $formula',
              style: pw.TextStyle(
                fontSize: 9.2,
                fontWeight: pw.FontWeight.bold,
                color: ink,
              ),
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Konsep & Lokasi: $concept ($location)',
            style: pw.TextStyle(fontSize: 9, color: ink, lineSpacing: 2),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Contoh Manual & Output: $manual',
            style: pw.TextStyle(fontSize: 9, color: muted, lineSpacing: 2),
          ),
          if (includeScreenshotSlot) ...[
            pw.SizedBox(height: 5),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#FAFAF8'),
                border: pw.Border.all(color: border, style: pw.BorderStyle.dashed),
              ),
              child: pw.Text(
                '[Slot Lampiran Screenshot Aplikasi — $title]',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: 8.2, color: muted),
              ),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget styledTable({
    required List<String> headers,
    required List<List<String>> rows,
    Map<int, pw.TableColumnWidth>? columnWidths,
  }) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      columnWidths: columnWidths,
      headerStyle: pw.TextStyle(
        fontSize: 8.6,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: pw.BoxDecoration(color: teal),
      cellStyle: pw.TextStyle(fontSize: 8.3, color: ink, lineSpacing: 2),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      border: pw.TableBorder.all(color: border, width: 0.6),
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.white),
      rowDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#FAFAF8')),
    );
  }

  pw.Widget pageFooter(pw.Context ctx) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 8),
        padding: const pw.EdgeInsets.only(top: 5),
        decoration: pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: border, width: 0.7)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Laporan Project UAS Semester 3 — TravelMate (Flutter & Firebase)',
              style: pw.TextStyle(fontSize: 8, color: muted),
            ),
            pw.Text(
              'Halaman ${ctx.pageNumber} dari ${ctx.pagesCount}',
              style: pw.TextStyle(fontSize: 8, color: muted),
            ),
          ],
        ),
      );

  // ==================== HALAMAN 1: SAMPUL ====================
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (ctx) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 28, vertical: 34),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: teal, width: 2),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
        ),
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: pw.BoxDecoration(
                    color: teal,
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(99)),
                  ),
                  child: pw.Text(
                    'LAPORAN PROJECT UJIAN AKHIR SEMESTER (UAS)',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                pw.SizedBox(height: 22),
                pw.Text(
                  'TRAVELMATE',
                  style: pw.TextStyle(
                    fontSize: 28,
                    fontWeight: pw.FontWeight.bold,
                    color: ink,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Aplikasi Perencanaan Perjalanan Wisata Berbasis Flutter,\nLiquid Glass UI, dan Firebase',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: teal,
                    lineSpacing: 4,
                  ),
                ),
                pw.SizedBox(height: 16),
                pw.Text(
                  'Sistem Mobile Multi-Role (Wisatawan, Pengelola Destinasi, Administrator),\n'
                  'Saldo & Top-Up QRIS/Bank, Daftar Tiket Online, Pencairan Mitra,\n'
                  'Public API (Open-Meteo, Nominatim, OSRM), serta 22 Fitur Matematika & Logika SC3.',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 9.8,
                    color: muted,
                    lineSpacing: 3.5,
                  ),
                ),
                pw.SizedBox(height: 18),
                pw.Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: pw.WrapAlignment.center,
                  children: [
                    for (final tag in [
                      'Flutter 3.47.2 & Dart 3.13.2',
                      'Liquid Glass UI v1.29.0',
                      'Firebase Auth & Firestore',
                      '3 Role Security Rules',
                      '22 Fitur SC3 (15/15 Pass)',
                    ])
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: pw.BoxDecoration(
                          color: surface,
                          border: pw.Border.all(color: border),
                          borderRadius: const pw.BorderRadius.all(
                            pw.Radius.circular(99),
                          ),
                        ),
                        child: pw.Text(
                          tag,
                          style: pw.TextStyle(
                            fontSize: 8.2,
                            fontWeight: pw.FontWeight.bold,
                            color: ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#FAFAF8'),
                border: pw.Border.all(color: border),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Table(
                columnWidths: const {
                  0: pw.FlexColumnWidth(2),
                  1: pw.FlexColumnWidth(3),
                },
                children: [
                  for (final row in [
                    ['Nama Mahasiswa', ': $namaMahasiswa'],
                    ['NIM', ': $nimMahasiswa'],
                    ['Semester / Kelas', ': $kelasMahasiswa'],
                    ['Mata Kuliah', ': Pemrograman Mobile / Project UAS SC3'],
                    ['Firebase Project ID', ': mobileapp-f1523'],
                    ['Hasil Unit & Widget Test', ': 15 / 15 Test Lulus (flutter test)'],
                  ])
                    pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 4),
                          child: pw.Text(
                            row[0],
                            style: pw.TextStyle(
                              fontSize: 9.8,
                              fontWeight: pw.FontWeight.bold,
                              color: muted,
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 4),
                          child: pw.Text(
                            row[1],
                            style: pw.TextStyle(fontSize: 9.8, color: ink),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            pw.Column(
              children: [
                pw.Text(
                  'PROGRAM STUDI ${programStudi.toUpperCase()}',
                  style: pw.TextStyle(
                    fontSize: 10.5,
                    fontWeight: pw.FontWeight.bold,
                    color: ink,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'TAHUN AKADEMIK 2026',
                  style: pw.TextStyle(fontSize: 9.5, color: muted),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  // ==================== ISI LAPORAN (BAB I – VII + LAMPIRAN) ====================
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(48, 42, 42, 42),
      footer: pageFooter,
      build: (ctx) => [
        // ----- BAB I -----
        h1('BAB I — PENDAHULUAN'),
        h2('1.1 Latar Belakang'),
        body(
          'Perencanaan perjalanan wisata menuntut koordinasi antara pemilihan destinasi, pengaturan jadwal kunjungan (itinerary), perhitungan biaya transportasi dan penginapan, pembagian biaya antar peserta, serta pemantauan cuaca dan rute jalan. Di sisi lain, pengelola tempat wisata lokal (seperti pengelola curug dan wisata alam) membutuhkan pencatatan pendaftaran pengunjung secara daring (online booking) yang transparan beserta pencairan pendapatan tiket yang terverifikasi.',
        ),
        body(
          'Untuk menjawab kebutuhan tersebut, dikembangkan aplikasi mobile TravelMate berbasis Flutter, Liquid Glass UI (liquid_glass_widgets v1.29.0), dan Firebase (Authentication & Cloud Firestore) dengan sistem 3 role (Wisatawan, Pengelola Destinasi/Mitra, dan Administrator), ekosistem saldo/top-up/booking/pencairan, integrasi 3 Public API nyata (Open-Meteo, Nominatim, OSRM), visualisasi grafik fl_chart, ekspor laporan PDF, serta 22 fitur Matematika dan Logika SC3.',
        ),
        h2('1.2 Rumusan Masalah'),
        bullets([
          'Bagaimana membangun aplikasi mobile perencanaan wisata menggunakan Flutter dan komponen resmi Liquid Glass UI secara konsisten dan responsif?',
          'Bagaimana menerapkan autentikasi 3 role (user, mitra, admin) beserta otorisasi server-side menggunakan Cloud Firestore Security Rules?',
          'Bagaimana mengimplementasikan validasi saldo, top-up QRIS/Rekening dengan bukti transfer, verifikasi foto kepemilikan Mitra, booking tiket online, dan pencairan saldo berbasis transaksi atomik Firestore?',
          'Bagaimana mengintegrasikan 3 Public API nyata dan menerapkan 12 fitur wajib + 10 fitur lanjutan Matematika & Logika SC3 langsung pada fitur aplikasi?',
        ]),
        h2('1.3 Tujuan dan Manfaat'),
        bullets([
          'Menghasilkan aplikasi mobile TravelMate berbasis Flutter & Firebase (mobileapp-f1523) yang berfungsi nyata tanpa backend terpisah.',
          'Bagi Wisatawan (user): memudahkan pencarian wisata, simulasi jarak & BBM kendaraan, daftar tiket online pakai saldo, itinerary, budget planner, pengeluaran, dan laporan PDF.',
          'Bagi Pengelola Destinasi (mitra): mempermudah pendaftaran objek wisata, pemantauan jumlah pendaftar/pengunjung real-time, check-in pengunjung, dan pencairan pendapatan tiket.',
          'Bagi Administrator (admin): menyediakan panel mobile untuk ACC Top-Up Saldo, ACC Akun Mitra, ACC Pencairan Mitra, publikasi destinasi, moderasi ulasan, dan statistik sistem.',
        ]),

        // ----- BAB II -----
        pw.NewPage(),
        h1('BAB II — LANDASAN TEORI'),
        bullets([
          'Flutter (3.47.2) & Dart (3.13.2): Framework UI lintas platform dengan kompilasi native AOT, performa 60/120 fps, sound null safety, serta dukungan pemrograman asinkron (Future & Stream).',
          'Liquid Glass UI (liquid_glass_widgets v1.29.0): Implementasi desain Apple iOS 27 di Flutter (GlassScaffold, GlassAppBar, GlassTabBar.bottom, GlassModalSheet, GlassDialog, GlassToast). Efek kaca dibatasi pada bilah navigasi/overlay sedangkan konten scroll memakai GlassSurfaceStyle.solid agar kontras dan performa tetap optimal.',
          'Firebase Authentication: Layanan autentikasi resmi Email/Password dengan manajemen sesi token aman tanpa menyimpan kata sandi di basis data.',
          'Cloud Firestore & Security Rules: Database dokumen NoSQL real-time dengan dukungan subkoleksi, composite index, WriteBatch, runTransaction, dan validasi otorisasi langsung di server (firestore.rules).',
          'State Management Provider (6.1.6): Memisahkan lapisan UI dari pengelolaan state melalui ChangeNotifier (ThemeProvider, AuthProvider, DestinationProvider, TripProvider, AdminProvider).',
          'Public REST API: Open-Meteo (cuaca & prakiraan 7 hari), OpenStreetMap Nominatim (geocoding dengan header User-Agent dan rate limit >= 1,1 detik), serta OSRM (rute jalan, jarak km, durasi menit, dan GeoJSON polyline untuk flutter_map).',
          'Matematika & Logika Pemrograman (SC3): Aritmetika finansial, trigonometri bola Haversine, pencarian MIN, sorting multikriteria, percabangan IF-ELSE berurutan, heuristik Nearest Neighbor, dan pembobotan keputusan Simple Additive Weighting (SAW).',
        ]),

        // ----- BAB III -----
        pw.NewPage(),
        h1('BAB III — ANALISIS DAN PERANCANGAN SISTEM'),
        h2('3.1 Pembagian 3 Role & Identitas Visual (WCAG AA >= 4.5:1)'),
        styledTable(
          headers: ['Role Firestore', 'Label & Aksen Warna', 'Hak Akses & Ruang Kerja Utama'],
          columnWidths: const {
            0: pw.FlexColumnWidth(1.2),
            1: pw.FlexColumnWidth(1.8),
            2: pw.FlexColumnWidth(4.0),
          },
          rows: [
            [
              'user',
              'Wisatawan\nTeal (#0F766E / #2DD4BF)\nKontras 5.47:1 – 10.11:1',
              '5 Tab (Beranda, Jelajah, Trip, Laporan, Profil). Top-Up Saldo (QRIS/Bank + bukti), Booking Tiket Online, Simulasi Jarak & BBM SC3, My Trip, Itinerary, Budget, Expense, Maps OSRM, Cuaca Open-Meteo, Grafik & PDF.',
            ],
            [
              'mitra',
              'Pengelola Destinasi\nTeal Terpadu (#0F766E / #2DD4BF) + Badge MITRA\nKontras 5.47:1 – 10.11:1',
              'Daftar dengan wajib unggah foto bukti kepemilikan/lokasi wisata & menunggu ACC Admin. Setelah aktif: 4 Tab (Ringkasan, Tempat Saya, Pengunjung + Check-In, Saldo & Pencairan Withdraw).',
            ],
            [
              'admin',
              'Administrator\nTeal Terpadu (#0F766E / #2DD4BF) + Badge ADMIN\nKontras 5.47:1 – 10.11:1',
              'Dilarang dari form registrasi publik (dibuat aman via Firebase Console). 4 Tab (Ringkasan, Katalog, Komunitas, Sistem): ACC Top-Up User, ACC Akun Mitra, ACC/Refund Pencairan Mitra, CRUD & Publikasi Destinasi/Kategori, Moderasi Ulasan.',
            ],
          ],
        ),
        h2('3.2 Struktur 10 Koleksi Cloud Firestore (mobileapp-f1523)'),
        styledTable(
          headers: ['Koleksi / Path', 'Doc ID', 'Field Utama & Strategi Konsistensi'],
          columnWidths: const {
            0: pw.FlexColumnWidth(1.9),
            1: pw.FlexColumnWidth(1.0),
            2: pw.FlexColumnWidth(4.1),
          },
          rows: [
            ['users/{uid}', 'UID Auth', 'uid, name, email, phone, photoUrl, role, balance, mitraStatus, mitraBusinessName, mitraProofBase64, mitraAdminNote, createdAt, updatedAt.'],
            ['users/{uid}/favorites/{destId}', 'destinationId', 'destinationId, createdAt — cek O(1) dan anti duplikasi favorit.'],
            ['categories/{id}', 'Auto-ID', 'id, name, description, imageUrl, createdAt, updatedAt.'],
            ['destinations/{id}', 'Auto-ID', 'id, categoryId, ownerId, name, description, address, latitude, longitude, ticketPrice, openingHours, dailyQuota, facilities, rating, status (draft/published/archived).'],
            ['trips/{tripId}', 'Auto-ID', 'id, userId, tripName, startDate, endDate, participantCount, budget, status (5 status), notes. Hapus cascade memakai WriteBatch.'],
            ['trips/{tripId}/destinations/{id}', 'Auto-ID', 'id, destinationId, visitDate, startTime, endTime, visitOrder, durationMinutes, notes. Reorder atomik via WriteBatch.'],
            ['budgets/{id}', 'Auto-ID', 'id, tripId, userId, category (6 kategori), estimatedAmount, actualAmount, description.'],
            ['expenses/{id}', 'Auto-ID', 'id, tripId, userId, budgetId, description, amount, expenseDate, category. Sinkronisasi budget & potong saldo via runTransaction.'],
            ['reviews/{id}', 'Auto-ID', 'id, userId, userName, destinationId, rating (1-5), comment.'],
            ['topup_requests/{id}', 'Auto-ID', 'userId, amount (>=10rb), paymentMethod (qris/bca/bri/mandiri/bni), proofImageBase64, status. ACC Admin via runTransaction anti double-ACC.'],
            ['bookings/{id}', 'Auto-ID', 'bookingCode (TM-XXXXXX), userId, destinationId, mitraId, visitDate, visitorCount, totalPrice, status (confirmed/checked_in). Potong saldo User & tambah saldo Mitra atomik.'],
            ['withdraw_requests/{id}', 'Auto-ID', 'mitraId, amount (>=20rb), bankName, accountNumber, accountHolder, status, transferProofBase64. Escrow saldo; jika ditolak Admin saldo otomatis refund.'],
          ],
        ),
        callout(
          'Keamanan Server-Side (firestore.rules & 6 Composite Indexes)',
          'Aturan keamanan pada firestore.rules sudah dikompilasi dan di-deploy ke mobileapp-f1523 dengan kebijakan default deny. User dilarang mendaftar sebagai admin, dilarang mengubah field role/mitraStatus sendiri, dan dilarang menaikkan saldo sendiri. Hanya isAdmin() yang boleh meng-ACC top-up, verifikasi Mitra, pencairan saldo, serta publikasi destinasi.',
          accent: blue,
        ),

        // ----- BAB IV -----
        pw.NewPage(),
        h1('BAB IV — IMPLEMENTASI SISTEM'),
        h2('4.1 Pemetaan Modul & File Utama'),
        styledTable(
          headers: ['Modul', 'Lokasi File', 'Ringkasan Implementasi'],
          columnWidths: const {
            0: pw.FlexColumnWidth(1.5),
            1: pw.FlexColumnWidth(2.4),
            2: pw.FlexColumnWidth(3.1),
          },
          rows: [
            ['Entry & Root', 'lib/main.dart, lib/app.dart, lib/firebase_options.dart', 'Inisialisasi FirebaseBootstrap + LiquidGlassWidgets.initialize(), MultiProvider, tema adaptif 3 role, dan AuthGate.'],
            ['Auth 3 Role', 'lib/features/auth/ (splash, onboarding, login, register, forgot_password, auth_gate)', 'Registrasi Wisatawan atau Mitra (+ bukti foto kepemilikan), layar tunggu MitraPendingScreen, validasi role real-time via watchUser().'],
            ['Menu User (B–K)', 'lib/features/ (home, explore, destination, trip, budget, maps, weather, reports, profile, wallet)', '5 tab utama + Detail Destinasi (Booking Online + Ulasan + Favorit), Top-Up QRIS/Bank, Tiket Online Saya, Simulasi SC3, Peta OSRM, Cuaca Open-Meteo, Grafik fl_chart & Ekspor PDF.'],
            ['Menu Mitra', 'lib/features/mitra/screens/mitra_bottom_shell.dart', '4 tab Pengelola (Ringkasan pendapatan/pengunjung, CRUD Tempat Wisata, Daftar Pengunjung + Check-In, Pengajuan Pencairan Saldo).'],
            ['Menu Admin', 'lib/features/admin/screens/ (dashboard, catalog, community, settings)', '4 tab Admin Mobile: statistik + grafik perjalanan + ringkasan pengguna, CRUD Destinasi/Kategori, ACC Top-Up, ACC Mitra, ACC/Refund Pencairan, Moderasi Ulasan.'],
            ['15 Services', 'lib/data/services/*.dart', '11 Firebase Services + WeatherService (Open-Meteo cache 15 mnt), GeocodingService (Nominatim throttle 1.1 dtk), RouteService (OSRM polyline), PdfReportService.'],
          ],
        ),
        h2('4.2 Integrasi 3 Public API Nyata'),
        bullets([
          'Open-Meteo (WeatherService): endpoint api.open-meteo.com/v1/forecast mengambil suhu, kondisi cuaca, kecepatan angin, kelembapan, peluang hujan, dan prakiraan 7 hari dengan cache memori 15 menit serta penanganan error offline & tombol Coba Lagi.',
          'Nominatim OSM (GeocodingService): endpoint nominatim.openstreetmap.org/search menyertakan header User-Agent TravelMateUAS/1.0, throttle minimal 1,1 detik antar permintaan, dan cache hasil pencarian.',
          'OSRM (RouteService): endpoint router.project-osrm.org/route/v1/driving menghasilkan jarak jalan aktual (km), estimasi durasi (menit), serta koordinat GeoJSON polyline yang ditampilkan di atas flutter_map.',
        ]),

        // ----- BAB V -----
        pw.NewPage(),
        h1('BAB V — IMPLEMENTASI MATEMATIKA DAN LOGIKA SC3'),
        body(
          'Seluruh rumus diimplementasikan sebagai fungsi murni pada lib/core/utils/sc3_calculator.dart, dipakai langsung pada alur aplikasi, dan diuji otomatis melalui 14 unit test di test/sc3_calculator_test.dart.',
        ),
        h2('5.1 Rincian 12 Fitur Wajib SC3'),
        sc3Box(
          title: '1. Total Biaya Perjalanan',
          formula: 'Total = Transportasi + Penginapan + Tiket + Makanan + Belanja + Tambahan',
          concept: 'Menjumlahkan 6 kategori biaya dengan validasi setiap komponen >= 0.',
          location: 'Trip -> Budget, Simulasi SC3, Laporan',
          manual: '470.000 + 900.000 + 200.000 + 600.000 + 250.000 + 80.000 = Rp 2.500.000 (Unit Test: 2500000).',
          includeScreenshotSlot: true,
        ),
        sc3Box(
          title: '2. Biaya Per Orang (Patungan / Split Bill)',
          formula: 'Biaya Per Orang = Total Biaya / Jumlah Peserta   (validasi Peserta > 0)',
          concept: 'Membagi biaya merata antar peserta; melempar ArgumentError jika peserta <= 0.',
          location: 'Trip -> Budget, Simulasi SC3, Laporan PDF',
          manual: 'Rp 2.500.000 / 4 peserta = Rp 625.000 / orang (Unit Test: 625000; 0 peserta -> ArgumentError).',
        ),
        sc3Box(
          title: '3. Biaya Transportasi',
          formula: 'Biaya Transportasi = (Jarak x Tarif per Km) + Biaya Tambahan',
          concept: 'Menghitung estimasi biaya transport dengan tarif/km yang bisa dikonfigurasi user.',
          location: 'Kalkulator SC3 di Tab Budget & Halaman Peta',
          manual: '(120 km x Rp 3.500) + Rp 50.000 = Rp 470.000 (Unit Test: 470000).',
        ),
        sc3Box(
          title: '4. Biaya Penginapan & 5. Biaya Tiket Wisata',
          formula: 'Penginapan = Harga/Malam x Malam x Kamar  |  Tiket = Harga Tiket x Pengunjung',
          concept: 'Menghitung biaya hotel & biaya tiket masuk (terhubung langsung ke Booking Online & validasi saldo).',
          location: 'Detail Destinasi, Booking Online, Kalkulator SC3',
          manual: 'Penginapan: 450.000 x 2 x 1 = Rp 900.000. Tiket: 50.000 x 4 = Rp 200.000.',
        ),
        sc3Box(
          title: '6. Sisa Anggaran & 7. Persentase Penggunaan Anggaran',
          formula: 'Sisa = Anggaran - Aktual  |  Persentase = (Aktual / Anggaran) x 100%',
          concept: 'Menghitung sisa dana (mendukung nilai negatif bila defisit) dan persentase dengan penjagaan anggaran == 0.',
          location: 'Beranda, Tab Budget, Laporan',
          manual: 'Anggaran 3.000.000, Aktual 2.400.000 -> Sisa Rp 600.000 (80,0%). Anggaran 0 & Aktual 0 -> 0,0%.',
        ),
        sc3Box(
          title: '8. Jarak Haversine & 9. Estimasi Waktu Matematis',
          formula: 'd = 2R * atan2(sqrt(a), sqrt(1-a)), R = 6371 km  |  Waktu = Jarak / Kecepatan',
          concept: 'Menghitung jarak garis lurus permukaan bumi (diberi label eksplisit bukan jarak jalan) dan waktu matematis, dibandingkan dengan jarak & durasi nyata OSRM.',
          location: 'Peta & Rute, Simulasi SC3, Explore',
          manual: 'Monas (-6.1754, 106.8272) ke Gedung Sate (-6.9025, 107.6188) = ~119,2 km. Waktu 150 km / 60 km/j = 2,5 jam.',
          includeScreenshotSlot: true,
        ),
        sc3Box(
          title: '10. Rekomendasi Termurah (MIN) & 11. Sorting/Ranking (4 Kriteria)',
          formula: 'MIN(ticketPrice) + tie-break rating tertinggi  |  Sort: Harga, Rating, Jarak, Estimasi Biaya',
          concept: 'Menemukan destinasi termurah untuk kartu Beranda serta 4 mode pengurutan tanpa memutasi list asli.',
          location: 'Beranda & Tab Jelajah',
          manual: 'Kawah Putih (30rb), Alun-Alun (10rb, 4.5), Balai Kota (10rb, 4.9) -> terpilih Balai Kota.',
        ),
        sc3Box(
          title: '12. Logika Kondisi Anggaran (IF-ELSE Berurutan)',
          formula: 'IF aktual > anggaran -> Melebihi; ELSE IF aktual >= 80% -> Hampir Habis; ELSE -> Aman',
          concept: 'Memeriksa kondisi > 100% lebih dahulu sebelum >= 80% agar tidak salah klasifikasi.',
          location: 'StatusBadge di Beranda, Budget, Simulasi SC3, Laporan',
          manual: 'Anggaran 2.000.000: Aktual 2,5jt (Melebihi), 1,6jt (Hampir Habis), 1.599.999 (Aman).',
          includeScreenshotSlot: true,
        ),

        h2('5.2 10 Fitur Matematis & Logika Lanjutan (Pengayaan Wisatawan)'),
        styledTable(
          headers: ['No', 'Fitur Lanjutan SC3', 'Rumus / Algoritma', 'Hasil Unit Test'],
          columnWidths: const {
            0: pw.FlexColumnWidth(0.5),
            1: pw.FlexColumnWidth(2.0),
            2: pw.FlexColumnWidth(2.7),
            3: pw.FlexColumnWidth(1.8),
          },
          rows: [
            ['13', 'Rata-rata Pengeluaran', 'Total Aktual / Jumlah Transaksi', '900rb / 3 = Rp 300.000 (PASS)'],
            ['14', 'Persentase Penghematan', '((Estimasi - Aktual) / Estimasi) x 100%', '(2jt-1,6jt)/2jt = 20,0% (PASS)'],
            ['15', 'Durasi Perjalanan', '(endDate - startDate).inDays + 1', '20-22 Des = 3 hari (PASS)'],
            ['16', 'Optimasi Urutan Kunjungan', 'Nearest Neighbor Haversine', 'Jkt -> Bgr -> Bdg -> Sby (PASS)'],
            ['17', 'Jarak Pulang-Pergi (PP)', 'isRoundTrip ? Jarak x 2 : Jarak', '120 km PP = 240 km (PASS)'],
            ['18', 'Kebutuhan BBM Kendaraan', 'Jarak Total / Konsumsi (Motor 40, Mobil 12, Minibus 8)', '240 / 12 = 20,0 liter (PASS)'],
            ['19', 'Biaya BBM + Tol/Parkir', '(Liter x Harga BBM) + Tol & Parkir', '(20 x 10rb) + 50rb = 250rb (PASS)'],
            ['20', 'Batas Belanja Harian', 'Sisa Anggaran / Jumlah Hari', '600rb / 3 = Rp 200rb/hari (PASS)'],
            ['21', 'Estimasi Jam Tiba (ETA)', 'Jam Berangkat + (Jarak / Kecepatan)', '07:00 + 2 jam = 09:00 (PASS)'],
            ['22', 'Rekomendasi Multi-Kriteria (SAW)', 'Bobot 40% Harga + 35% Rating + 25% Jarak', 'Destinasi worth-it #1 (PASS)'],
          ],
        ),

        // ----- BAB VI -----
        pw.NewPage(),
        h1('BAB VI — PENGUJIAN APLIKASI'),
        h2('6.1 Hasil Pengujian Otomatis (Terverifikasi Nyata)'),
        styledTable(
          headers: ['Jenis Pengujian', 'File / Target', 'Cakupan', 'Hasil Aktual'],
          rows: [
            ['Unit Test SC3', 'test/sc3_calculator_test.dart', '12 fitur wajib + 10 fitur lanjutan + edge case', '14 / 14 LULUS'],
            ['Widget Test', 'test/widget_test.dart', 'Render TravelMateApp Onboarding -> LoginScreen', '1 / 1 LULUS'],
            ['Firestore Security Rules', 'firestore.rules -> mobileapp-f1523', 'Kompilasi & deploy 10 koleksi + 6 indexes', 'BERHASIL LIVE'],
          ],
        ),
        h2('6.2 Checklist Pengujian Manual End-to-End di Perangkat Android'),
        body(
          'Tabel berikut digunakan untuk mencatat hasil uji langsung di HP Android / Emulator saat demo UAS (tidak dikarang sebelum pengujian fisik dilakukan):',
        ),
        styledTable(
          headers: ['Kategori', 'Skenario Uji', 'Ekspektasi', 'Status'],
          columnWidths: const {
            0: pw.FlexColumnWidth(1.3),
            1: pw.FlexColumnWidth(2.6),
            2: pw.FlexColumnWidth(2.4),
            3: pw.FlexColumnWidth(0.9),
          },
          rows: [
            ['Auth 3 Role', 'Register User, Register Mitra (+ foto bukti), Login Admin, Password salah, Role invalid', 'Routing sesuai role; Mitra tunggu ACC; role invalid otomatis signOut', '[  ]'],
            ['Security Rules', 'User ubah role/saldo sendiri; Mitra ubah status destinasi jadi published', 'Ditolak server Firestore (permission-denied)', '[  ]'],
            ['Top-Up & ACC', 'User pilih QRIS/Bank + kirim bukti foto -> Admin cek & ACC', 'Status Disetujui & saldo User bertambah real-time', '[  ]'],
            ['Mitra & Booking', 'Admin ACC Mitra & publish Curug -> User daftar online -> Mitra Check-In -> Withdraw', 'Saldo User terpotong, saldo Mitra naik, tiket TM-XXXXXX terbit, pencairan tercatat', '[  ]'],
            ['Trip & SC3', 'Trip, Itinerary (tanggal/jam/reorder/optimasi), Budget, Expense, Simulasi SC3', 'Perhitungan cocok dengan hitung manual & badge 80% / >100% muncul tepat', '[  ]'],
            ['Public API', 'Open-Meteo, Nominatim, OSRM saat online dan mode pesawat (offline)', 'Online data/rute nyata tampil; offline error ramah + tombol Coba Lagi', '[  ]'],
            ['Report & PDF', 'Grafik PieChart & BarChart kategori + Ekspor Laporan PDF', 'Grafik akurat & dokumen PDF siap cetak/bagikan', '[  ]'],
          ],
        ),

        // ----- BAB VII -----
        pw.NewPage(),
        h1('BAB VII — PENUTUP'),
        h2('7.1 Kesimpulan'),
        bullets([
          'TravelMate berhasil dibangun lengkap berbasis Flutter, Liquid Glass UI (liquid_glass_widgets v1.29.0), dan Firebase (mobileapp-f1523) untuk platform mobile.',
          'Sistem 3 role (user, mitra, admin) beserta validasi saldo, Top-Up QRIS/Bank, verifikasi foto kepemilikan Mitra, daftar tiket online, dan pencairan saldo Mitra diamankan di server melalui firestore.rules dan transaksi atomik.',
          'Sebanyak 12 fitur wajib + 10 fitur lanjutan Matematika & Logika SC3 terintegrasi nyata di dalam aplikasi dan seluruh 15/15 pengujian otomatis dinyatakan lulus.',
          'Integrasi 3 Public API nyata (Open-Meteo, Nominatim, OSRM), grafik fl_chart, dan ekspor laporan PDF berjalan dalam antarmuka konsisten berstandar kontras WCAG AA.',
        ]),
        h2('7.2 Saran'),
        bullets([
          'Menambahkan notifikasi push (Firebase Cloud Messaging) ketika Admin menyetujui Top-Up, Akun Mitra, atau Pencairan Saldo.',
          'Menambahkan penyimpanan cache peta tile lokal agar informasi rute tetap dapat dibaca saat sinyal lemah di area pegunungan.',
        ]),
        h2('DAFTAR PUSTAKA'),
        bullets([
          'Google LLC. (2026). Flutter Documentation — Build apps for any screen. https://docs.flutter.dev/',
          'Google LLC. (2026). Dart Language Documentation. https://dart.dev/guides',
          'Invertase & Google. (2026). FlutterFire Official Documentation. https://firebase.flutter.dev/',
          'Zippenfenig, P. (2026). Open-Meteo Free Weather Forecast API. https://open-meteo.com/en/docs',
          'OpenStreetMap Foundation. (2026). Nominatim Usage Policy. https://operations.osmfoundation.org/policies/nominatim/',
          'Project OSRM Contributors. (2026). OSRM HTTP API Documentation. https://project-osrm.org/docs/v5.24.0/api/',
          'W3C. (2023). Web Content Accessibility Guidelines (WCAG) 2.1. https://www.w3.org/TR/WCAG21/',
        ]),

        // ----- LAMPIRAN -----
        pw.NewPage(),
        h1('LAMPIRAN — PANDUAN VIDEO DEMONSTRASI SC3'),
        body(
          'Durasi ideal: 10–12 menit. Untuk setiap fitur SC3 yang didemonstrasikan, jelaskan secara runtut: Konsep -> Rumus -> Input -> Proses -> Output.',
        ),
        styledTable(
          headers: ['Durasi', 'Segmen', 'Alur Layar & Poin Presentasi'],
          columnWidths: const {
            0: pw.FlexColumnWidth(1.1),
            1: pw.FlexColumnWidth(1.8),
            2: pw.FlexColumnWidth(4.1),
          },
          rows: [
            ['00:00-00:45', 'Pembukaan', 'Perkenalan nama/NIM, tujuan TravelMate, arsitektur Flutter + Liquid Glass + Firebase (3 role) + 3 Public API.'],
            ['00:45-02:45', '3 Role & ACC Mitra', 'Daftar Mitra (Curug + foto bukti kepemilikan) -> layar tunggu -> Login Admin (badge ADMIN) -> Komunitas -> ACC Mitra -> Publikasikan destinasi Curug.'],
            ['02:45-04:45', 'Saldo, Booking & Cairkan', 'Login User -> validasi saldo kurang -> Top-Up QRIS/BCA + bukti foto -> Admin ACC -> saldo naik real-time -> Daftar Online Curug (SC3 #5) -> tiket TM-XXXXXX terbit -> Login Mitra (badge MITRA), lihat jumlah pengunjung, Check-In, ajukan Pencairan -> Admin ACC.'],
            ['04:45-06:30', 'Explore & Simulasi SC3', 'Tunjukkan Rekomendasi Termurah (SC3 #10) & 4 mode Sorting (SC3 #11). Buka Simulasi Biaya & Jarak: Haversine vs OSRM, PP x2, BBM Motor/Mobil/Minibus, ETA, patungan per orang, batas harian, dan skor SAW.'],
            ['06:30-08:30', 'Trip, Budget & Expense', 'Buat Trip -> Itinerary (tanggal/jam/reorder + Optimasi SC3) -> Kalkulator SC3 (#3, #4, #5) -> catat pengeluaran hingga status berubah Aman -> Hampir Habis (>=80%) -> Melebihi Anggaran (>100%) (SC3 #1, #2, #6, #7, #12).'],
            ['08:30-10:30', 'Public API, Grafik & PDF', 'Peta & Rute (OSM + Nominatim + OSRM polyline + banding Haversine & Waktu = Jarak/Kecepatan), Cuaca Open-Meteo (7 hari), Laporan (PieChart, BarChart estimasi vs aktual, Ekspor PDF).'],
            ['10:30-11:00', 'Penutup', 'Tunjukkan hasil flutter test (15/15 passed), rangkum hasil project, dan tutup presentasi.'],
          ],
        ),
        callout(
          'Tips Pembaruan Identitas Sampul PDF',
          'Buka file tool/generate_uas_report_pdf.dart, ubah konstanta namaMahasiswa, nimMahasiswa, kelasMahasiswa, dan programStudi di baris 9-12, lalu jalankan "dart run tool/generate_uas_report_pdf.dart" untuk menghasilkan ulang PDF dengan identitas lengkapmu.',
          accent: amber,
        ),
      ],
    ),
  );

  final outDir = Directory('docs');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }
  final outFile = File('docs/LAPORAN_UAS_TRAVELMATE.pdf');
  await outFile.writeAsBytes(await doc.save());
  stdout.writeln(
    'PDF berhasil dibuat: ${outFile.absolute.path} (${outFile.lengthSync()} bytes)',
  );
}
