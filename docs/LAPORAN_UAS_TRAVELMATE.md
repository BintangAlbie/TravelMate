# LAPORAN PROJECT UAS SEMESTER 3
## TRAVELMATE — APLIKASI PERENCANAAN PERJALANAN WISATA BERBASIS FLUTTER, LIQUID GLASS UI, DAN FIREBASE

> **Lokasi Project:** `c:\Users\bintang\Desktop\Mobile\uas`  
> **Firebase Project:** `mobileapp-f1523` (Authentication + Cloud Firestore + Security Rules + 6 Composite Indexes)  
> **Status Pengujian Otomatis:** `flutter test` — **15 / 15 LULUS** (14 Unit Test SC3 + 1 Widget Test)

---

## BAB I — PENDAHULUAN

### 1.1 Latar Belakang
Perencanaan perjalanan wisata sering kali masih dilakukan secara terpisah menggunakan catatan manual, kalkulator biasa, peta daring, dan aplikasi cuaca berbeda. Di sisi lain, pengelola destinasi lokal (seperti pengelola curug, wisata alam, dan taman rekreasi) juga membutuhkan pencatatan pendaftaran pengunjung online yang transparan serta pencairan pendapatan tiket yang terverifikasi.

**TravelMate** dikembangkan sebagai aplikasi mobile berbasis **Flutter** dan **Firebase** dengan antarmuka **Liquid Glass UI (`liquid_glass_widgets` v1.29.0)** yang menyatukan ekosistem 3 peran (**Wisatawan**, **Pengelola Destinasi / Mitra**, dan **Administrator**) bersama **12 fitur wajib + 10 fitur lanjutan Matematika & Logika SC3**, **validasi saldo & top-up QRIS/Rekening**, **booking tiket online**, **pencairan saldo Mitra**, **3 Public API nyata** (Open-Meteo, Nominatim, OSRM), grafik **`fl_chart`**, serta **ekspor laporan PDF**.

### 1.2 Rumusan Masalah
1. Bagaimana merancang dan membangun aplikasi mobile perencanaan wisata menggunakan Flutter dan komponen resmi Liquid Glass secara konsisten dan responsif?
2. Bagaimana menerapkan autentikasi 3 role (`user`, `mitra`, `admin`) beserta keamanan server-side menggunakan Cloud Firestore Security Rules?
3. Bagaimana mengimplementasikan sistem validasi saldo, top-up QRIS/Rekening dengan bukti transfer, verifikasi kepemilikan wisata Mitra, booking tiket online, dan pencairan saldo berbasis transaksi atomik Firestore?
4. Bagaimana mengintegrasikan Public API nyata (Open-Meteo, OpenStreetMap Nominatim, OSRM) dan menerapkan fitur matematika & logika SC3 secara nyata dalam alur aplikasi?

### 1.3 Tujuan
1. Membangun aplikasi mobile TravelMate yang fungsional untuk Wisatawan (`user`), Pengelola Destinasi (`mitra`), dan Administrator (`admin`).
2. Menerapkan otorisasi ketat berbasis Firebase Authentication dan Firestore Security Rules (10 koleksi).
3. Mengintegrasikan perhitungan SC3 (biaya total, per orang, transportasi/BBM, penginapan, tiket, sisa & persentase anggaran, Haversine, waktu/ETA, rekomendasi termurah & multi-kriteria SAW, sorting 4 kriteria, logika kondisi anggaran, serta optimasi urutan kunjungan) langsung pada fitur aplikasi.
4. Menyediakan laporan perjalanan dengan grafik visual (`fl_chart`) dan ekspor PDF (`pdf` + `printing`).

### 1.4 Manfaat
- **Bagi Wisatawan (`user`):** memudahkan pencarian wisata, simulasi jarak & BBM, pendaftaran tiket online dengan validasi saldo, penyusunan itinerary, pengendalian anggaran, dan cetak laporan PDF.
- **Bagi Pengelola Destinasi (`mitra`):** mempermudah pendaftaran tempat wisata, pemantauan jumlah pendaftar & pengunjung online secara real-time, check-in pengunjung, serta pencairan pendapatan tiket.
- **Bagi Administrator (`admin`):** menyediakan panel verifikasi mobile untuk ACC Top-Up Saldo, ACC Akun Mitra (berdasarkan foto bukti kepemilikan), ACC Pencairan Saldo Mitra, publikasi destinasi, moderasi ulasan, dan statistik sistem.

---

## BAB II — LANDASAN TEORI

- **Flutter (`3.47.2`) & Dart (`3.13.2`):** Framework mobile lintas platform dengan performa 60/120 fps dan *sound null safety*.
- **Liquid Glass UI (`liquid_glass_widgets` v1.29.0):** Pustaka widget Cupertino bergaya iOS 27 dengan efek refraksi kaca pada bilah navigasi (`GlassScaffold`, `GlassAppBar`, `GlassTabBar.bottom`) serta permukaan solid (`GlassSurfaceStyle.solid`) pada kartu konten scroll untuk menjaga keterbacaan dan performa GPU.
- **Firebase Authentication & Cloud Firestore:** Autentikasi Email/Password tanpa menyimpan sandi di database, penyimpanan dokumen NoSQL real-time, transaksi atomik (`runTransaction`), *batch write* (`WriteBatch`), dan kontrol akses server-side (`firestore.rules`).
- **State Management (`provider`):** Pemisahan logika state (`ThemeProvider`, `AuthProvider`, `DestinationProvider`, `TripProvider`, `AdminProvider`) dari lapisan UI.
- **Public API (REST/JSON):**
  - **Open-Meteo** (`api.open-meteo.com`): data cuaca saat ini & prakiraan 7 hari.
  - **OpenStreetMap Nominatim** (`nominatim.openstreetmap.org`): pencarian lokasi & geocoding dengan `User-Agent` dan *rate-limiting* $\ge 1.1$ detik.
  - **OSRM** (`router.project-osrm.org`): perhitungan jarak jalan nyata, durasi tempuh, dan geometri rute polyline untuk `flutter_map`.
- **Matematika & Logika Pemrograman (SC3):** Aritmetika finansial, trigonometri bola (Haversine), pencarian nilai minimum (`MIN`), pengurutan (*sorting*), percabangan berurutan (`IF–ELSE`), heuristik *Nearest Neighbor*, dan pembobotan multi-kriteria (*Simple Additive Weighting* / SAW).

---

## BAB III — ANALISIS DAN PERANCANGAN

### 3.1 Arsitektur 3 Role & Identitas Visual (WCAG AA $\ge 4.5:1$)

| Role Firestore | Label di Aplikasi | Aksen Warna (Light / Dark) | Ruang Kerja & Hak Akses |
|---|---|---|---|
| **`user`** | Wisatawan | Teal Terpadu (`#0F766E` / `#2DD4BF`) | 5 tab (`Beranda`, `Jelajah`, `Trip`, `Laporan`, `Profil`) + Top-Up Saldo (QRIS/Bank), Booking Tiket Online, Simulasi SC3, Peta OSRM, Cuaca Open-Meteo, PDF. |
| **`mitra`** | Pengelola Destinasi | Teal Terpadu (`#0F766E` / `#2DD4BF`) + badge `MITRA` | Wajib unggah foto bukti kepemilikan saat daftar & menunggu ACC Admin. Setelah aktif: 4 tab (`Ringkasan`, `Tempat`, `Pengunjung`, `Saldo/Pencairan`) + Check-in pengunjung. |
| **`admin`** | Administrator | Teal Terpadu (`#0F766E` / `#2DD4BF`) + badge `ADMIN` | Tidak bisa dipilih dari form Daftar (dibuat aman via Firebase Console). 4 tab (`Ringkasan`, `Katalog`, `Komunitas`, `Sistem`) untuk ACC Top-Up, ACC Mitra, ACC Withdraw, CRUD Destinasi/Kategori, Moderasi Ulasan. |

### 3.2 Struktur 10 Koleksi Cloud Firestore (`mobileapp-f1523`)

1. **`users/{uid}`**: `uid`, `name`, `email`, `phone`, `photoUrl`, `role` (`user`/`mitra`/`admin`), `balance`, `mitraStatus` (`pending`/`approved`/`rejected`), `mitraBusinessName`, `mitraProofBase64`, `mitraAdminNote`, `createdAt`, `updatedAt`.
   - Subkoleksi **`users/{uid}/favorites/{destinationId}`**: `destinationId`, `createdAt`.
2. **`categories/{id}`**: `id`, `name`, `description`, `imageUrl`, `createdAt`, `updatedAt`.
3. **`destinations/{id}`**: `id`, `categoryId`, `ownerId`, `name`, `description`, `address`, `latitude`, `longitude`, `ticketPrice`, `openingHours`, `dailyQuota`, `imageUrls`, `facilities`, `rating`, `reviewCount`, `status` (`published`/`draft`/`archived`), `createdAt`, `updatedAt`.
4. **`trips/{tripId}`**: `id`, `userId`, `tripName`, `startDate`, `endDate`, `participantCount`, `budget`, `status` (`draft`/`planned`/`ongoing`/`completed`/`cancelled`), `notes`, `createdAt`, `updatedAt`.
   - Subkoleksi **`trips/{tripId}/destinations/{id}`**: `id`, `destinationId`, `visitDate`, `startTime`, `endTime`, `visitOrder`, `durationMinutes`, `notes`, `createdAt`.
5. **`budgets/{id}`**: `id`, `tripId`, `userId`, `category` (6 kategori), `estimatedAmount`, `actualAmount`, `description`, `createdAt`, `updatedAt`.
6. **`expenses/{id}`**: `id`, `tripId`, `userId`, `budgetId`, `description`, `amount`, `expenseDate`, `category`, `createdAt`, `updatedAt`.
7. **`reviews/{id}`**: `id`, `userId`, `userName`, `destinationId`, `rating`, `comment`, `createdAt`, `updatedAt`.
8. **`topup_requests/{id}`**: `id`, `userId`, `userName`, `userEmail`, `amount`, `paymentMethod` (`qris`/`bca`/`bri`/`mandiri`/`bni`), `destinationAccount`, `proofImageBase64`, `status` (`pending`/`approved`/`rejected`), `senderNote`, `adminNote`, `reviewedBy`, `reviewedAt`, `createdAt`, `updatedAt`.
9. **`bookings/{id}`**: `id`, `bookingCode` (`TM-XXXXXX`), `userId`, `userName`, `userEmail`, `destinationId`, `destinationName`, `mitraId`, `visitDate`, `visitorCount`, `ticketPrice`, `totalPrice`, `status` (`confirmed`/`checked_in`/`cancelled`), `notes`, `createdAt`, `updatedAt`.
10. **`withdraw_requests/{id}`**: `id`, `mitraId`, `mitraName`, `mitraEmail`, `amount`, `bankName`, `accountNumber`, `accountHolder`, `status` (`pending`/`approved`/`rejected`), `adminNote`, `transferProofBase64`, `reviewedBy`, `reviewedAt`, `createdAt`, `updatedAt`.

### 3.3 Keamanan Server-Side (`firestore.rules`)
- Default deny untuk semua path yang tidak didefinisikan.
- Registrasi publik hanya mengizinkan `role` bernilai `'user'` atau `'mitra'` (`'admin'` selalu ditolak), dengan `balance == 0`. Pendaftar `'mitra'` wajib berstatus `'pending'` dan menyertakan `mitraProofBase64`.
- User tidak dapat mengubah `role` sendiri, tidak dapat meng-ACC `mitraStatus` sendiri, dan tidak dapat menambah `balance` sendiri.
- Hanya `isAdmin()` yang dapat menyetujui `topup_requests`, memverifikasi `mitraStatus`, menyetujui/menolak `withdraw_requests`, dan memublikasikan destinasi (`published`).

---

## BAB IV — IMPLEMENTASI SISTEM

| Modul | Lokasi File | Fungsi Utama |
|---|---|---|
| Entry & Root | `lib/main.dart`, `lib/app.dart`, `lib/firebase_options.dart` | Inisialisasi Firebase (`mobileapp-f1523`) + `LiquidGlassWidgets`, `MultiProvider`, `AuthGate` 3 role. |
| Tema & Shared | `lib/theme/app_theme.dart`, `lib/widgets/floating_glass_pill.dart`, `lib/shared/widgets/` | Palet Light/Dark WCAG AA untuk 3 role, `FloatingGlassPill`, `StatusBadge`, `Loading/Empty/ErrorStateView`. |
| Auth & Verifikasi | `lib/features/auth/` (`splash`, `onboarding`, `login`, `register`, `forgot_password`, `auth_gate`) | Login/Register (Wisatawan & Mitra + bukti foto), Reset Password, routing otomatis sesuai role & status verifikasi. |
| Fitur User | `lib/features/home/`, `explore/`, `destination/`, `trip/`, `budget/`, `maps/`, `weather/`, `reports/`, `profile/`, `wallet/` | Dashboard, Explore + 4 sort, Detail + Booking Online + Ulasan + Favorit, My Trip + Itinerary + Budget + Expense, Simulasi SC3, Peta OSRM, Cuaca Open-Meteo, Grafik `fl_chart` + PDF, Top-Up QRIS/Bank, Tiket Saya, Profil. |
| Fitur Mitra | `lib/features/mitra/screens/mitra_pending_screen.dart`, `mitra_bottom_shell.dart` | Layar tunggu verifikasi, Dashboard pendapatan & pengunjung, CRUD tempat wisata milik sendiri, Daftar pengunjung + Check-in, Pengajuan Pencairan Saldo. |
| Fitur Admin | `lib/features/admin/screens/admin_bottom_shell.dart`, `admin_dashboard_screen.dart`, `admin_catalog_screen.dart`, `admin_community_screen.dart`, `admin_settings_screen.dart` | Statistik & grafik perjalanan, Ringkasan pengguna, CRUD & publikasi Destinasi/Kategori, ACC Top-Up User, ACC Akun Mitra, ACC/Refund Pencairan Mitra, Moderasi Ulasan. |
| Services | `lib/data/services/` (14 service) | `AuthService`, `UserService`, `CategoryService`, `DestinationService`, `TripService`, `BudgetService`, `ExpenseService`, `ReviewService`, `TopUpService`, `BookingService`, `WithdrawService`, `WeatherService`, `GeocodingService`, `RouteService`, `PdfReportService`. |

---

## BAB V — IMPLEMENTASI MATEMATIKA DAN LOGIKA SC3

Seluruh rumus berada di `lib/core/utils/sc3_calculator.dart` dan terverifikasi otomatis oleh `test/sc3_calculator_test.dart`.

### 5.1 12 Fitur Wajib SC3

| No | Fitur SC3 | Rumus / Logika | Input Contoh | Hasil Manual | Hasil Unit Test | Lokasi di Aplikasi |
|---|---|---|---|---|---|---|
| 1 | **Total Biaya Perjalanan** | $\text{Total} = \sum_{i=1}^{6} \text{Kategori}_i$ | 470rb + 900rb + 200rb + 600rb + 250rb + 80rb | Rp 2.500.000 | `2500000` (PASS) | Trip → Budget & Laporan |
| 2 | **Biaya Per Orang** | $\text{Total} / \text{Peserta},\ \text{Peserta}>0$ | Rp 2.500.000 / 4 | Rp 625.000 | `625000` (PASS; 0 → error) | Trip → Budget, Simulasi SC3, Laporan |
| 3 | **Biaya Transportasi** | $(\text{Jarak} \times \text{Tarif/km}) + \text{Tambahan}$ | $(120 \times 3.500) + 50.000$ | Rp 470.000 | `470000` (PASS) | Kalkulator SC3 & Peta |
| 4 | **Biaya Penginapan** | $\text{Harga/Malam} \times \text{Malam} \times \text{Kamar}$ | $450.000 \times 2 \times 1$ | Rp 900.000 | `900000` (PASS) | Kalkulator SC3 & Simulasi SC3 |
| 5 | **Biaya Tiket** | $\text{Harga Tiket} \times \text{Pengunjung}$ | $50.000 \times 4$ | Rp 200.000 | `200000` (PASS) | Detail Destinasi, Booking Online, Kalkulator SC3 |
| 6 | **Sisa Anggaran** | $\text{Anggaran} - \text{Aktual}$ | $3.000.000 - 2.400.000$ | Rp 600.000 | `600000` (PASS; defisit `-350000`) | Beranda, Budget, Laporan |
| 7 | **Persentase Anggaran** | $(\text{Aktual} / \text{Anggaran}) \times 100\%$ | $(2.400.000 / 3.000.000) \times 100\%$ | 80.0% | `80.0%` (PASS; anggaran 0 aman) | Budget Progress Bar & PDF |
| 8 | **Jarak Haversine** | $d = 2R\operatorname{atan2}(\sqrt{a}, \sqrt{1-a}),\ R=6371\text{ km}$ | Monas `(-6.1754, 106.8272)` → Gedung Sate `(-6.9025, 107.6188)` | ~119.2 km *(garis lurus, bukan jarak jalan)* | `~119.2 km` (PASS) | Peta & Rute, Simulasi SC3, Explore |
| 9 | **Estimasi Waktu** | $\text{Jarak} / \text{Kecepatan}$ | $150\text{ km} / 60\text{ km/jam}$ | 2.5 jam | `2.5` (PASS; dibanding OSRM) | Peta & Rute, Simulasi SC3 |
| 10 | **Destinasi Termurah** | `MIN(ticketPrice)` + tie-break rating tertinggi | 30rb (4.8), 10rb (4.5), 10rb (4.9) | Taman Balai Kota (10rb, 4.9) | `id = '3'` (PASS) | Beranda |
| 11 | **Sorting & Ranking** | 4 kriteria (Termurah, Rating, Terdekat, Estimasi Terendah) | 3 destinasi berbeda harga/rating/jarak | Urutan tepat per mode | 4/4 mode tepat (PASS) | Tab Jelajah |
| 12 | **Kondisi Anggaran** | `IF aktual > anggaran → Melebihi; ELSE IF >= 80% → Hampir Habis; ELSE → Aman` | Anggaran 2jt; aktual 2.5jt / 1.6jt / 1.599.999 | Melebihi / Hampir Habis / Aman | 3/3 cabang tepat (PASS) | StatusBadge di Beranda, Budget, Laporan |

### 5.2 10 Fitur Matematis & Logika Lanjutan (Bonus Nilai UAS)
13. **Rata-rata Pengeluaran:** `Total Aktual / Jumlah Transaksi` (`Rp 900.000 / 3 = Rp 300.000`).
14. **Persentase Penghematan:** `((Estimasi - Aktual) / Estimasi) × 100%` (`20.0%`).
15. **Durasi Perjalanan (Hari):** `endDate - startDate + 1` (`3 hari`).
16. **Optimasi Urutan Kunjungan (*Nearest Neighbor Haversine*):** `Jakarta → Bogor → Bandung → Surabaya`.
17. **Jarak Pulang-Pergi (PP ×2 vs Sekali Jalan):** `120 km × 2 = 240 km`.
18. **Kebutuhan BBM per Kendaraan:** Motor (`40 km/L`), Mobil (`12 km/L`), Minibus (`8 km/L`) → `240 / 12 = 20 L`.
19. **Biaya BBM + Tol/Parkir:** `(20 L × Rp 10.000) + Rp 50.000 = Rp 250.000`.
20. **Batas Belanja Harian:** `Sisa Anggaran / Durasi Hari` (`Rp 600.000 / 3 = Rp 200.000/hari`).
21. **Estimasi Jam Tiba (ETA):** `07:00 + (120 / 60) = 09:00`.
22. **Rekomendasi Multi-Kriteria (SAW):** bobot `40% Harga + 35% Rating + 25% Jarak` menghasilkan skor `0–100`.

---

## BAB VI — PENGUJIAN

### 6.1 Pengujian Otomatis yang Sudah Lulus (Hasil Nyata)
- **Unit Test SC3 (`test/sc3_calculator_test.dart`):** **14 / 14 LULUS** (semua 12 fitur wajib + 10 fitur lanjutan + validasi input ilegal).
- **Widget Test (`test/widget_test.dart`):** **1 / 1 LULUS** (render Onboarding → navigasi ke halaman Login).
- **Kompilasi Security Rules (`firebase deploy --only firestore:rules`):** **LULUS & LIVE** di project `mobileapp-f1523`.

### 6.2 Daftar Uji Manual di Perangkat Android (Diisi Saat Demo & Pengambilan Screenshot)
| No | Skenario Uji | Ekspektasi | Hasil |
|---|---|---|---|
| 1 | Register **Wisatawan (`user`)** | Dokumen `users/{uid}` terbuat (`role: user, balance: 0`) → masuk Dashboard User | `[ ]` |
| 2 | Register **Pengelola (`mitra`)** + foto bukti | Dokumen `users/{uid}` (`role: mitra, mitraStatus: pending`) → masuk layar tunggu verifikasi | `[ ]` |
| 3 | Login **Admin** → ACC Akun Mitra | Cek foto bukti → ACC → akun Mitra langsung masuk Dashboard Mitra (Amber) | `[ ]` |
| 4 | Mitra tambah destinasi (Curug) → Admin publish | Status `Draft` → Admin ubah `Live` → tampil di Jelajah User | `[ ]` |
| 5 | User Top-Up Saldo (QRIS/Bank + foto bukti) → Admin ACC | Saldo User bertambah otomatis secara real-time | `[ ]` |
| 6 | User Daftar/Booking Online Curug (validasi saldo) | Saldo User berkurang, saldo Mitra bertambah, tiket `TM-XXXXXX` terbit, jumlah pengunjung Mitra bertambah | `[ ]` |
| 7 | Mitra Check-in Pengunjung & Ajukan Pencairan Saldo → Admin ACC | Status tiket jadi *Sudah Hadir*; saldo Mitra ditahan & dicairkan setelah ACC Admin | `[ ]` |
| 8 | User Trip → Itinerary (tanggal/jam/reorder/optimasi) → Budget → Expense → Report PDF | Grafik Pie/Bar akurat & dokumen PDF berhasil diekspor | `[ ]` |
| 9 | Public API (Open-Meteo, Nominatim, OSRM) online & offline | Online tampil data nyata; offline tampil pesan error ramah + tombol Coba Lagi | `[ ]` |

---

## BAB VII — PENUTUP

### 7.1 Kesimpulan
TravelMate berhasil dibangun secara lengkap dengan arsitektur modular Flutter + Liquid Glass UI + Firebase (`Authentication`, `Cloud Firestore`, `Security Rules`), mendukung **3 role (`user`, `mitra`, `admin`)**, sistem **saldo, top-up QRIS/Bank, booking tiket online, verifikasi bukti foto, dan pencairan saldo Mitra**, **3 Public API nyata**, **grafik `fl_chart` & ekspor PDF**, serta **22 perhitungan Matematika & Logika SC3** yang terverifikasi unit test otomatis (`15/15 passed`).

### 7.2 Saran
1. Penambahan *push notification* (Firebase Cloud Messaging) saat Admin menyetujui Top-Up, Akun Mitra, atau Pencairan Saldo.
2. Penambahan mode *offline caching* peta tile untuk daerah wisata dengan sinyal terbatas.

### Daftar Pustaka
1. Flutter Documentation — https://docs.flutter.dev/
2. Dart Language Guide — https://dart.dev/guides
3. FlutterFire Documentation — https://firebase.flutter.dev/
4. Open-Meteo Weather API — https://open-meteo.com/en/docs
5. OpenStreetMap Nominatim Usage Policy — https://operations.osmfoundation.org/policies/nominatim/
6. Project OSRM API — https://project-osrm.org/docs/v5.24.0/api/

---

## LAMPIRAN — NASKAH PANDUAN VIDEO DEMONSTRASI SC3 (10–12 MENIT)

1. **Perkenalan & Tujuan (0:00–0:45):** Nama, NIM, pengenalan **TravelMate** (3 role, Liquid Glass, Firebase, Public API, SC3).
2. **Alur 3 Role & Keamanan (0:45–3:00):**
   - Daftar **Mitra** (*Curug Cikaso*) + unggah foto bukti kepemilikan → tunjukkan layar tunggu verifikasi.
   - Login **Admin** (aksen Royal Blue) → buka **Komunitas → ACC Mitra** → cek foto bukti → **ACC** → tambah/publikasikan destinasi curug.
   - Login **Mitra** (aksen Amber) → tunjukkan Dashboard Pengelola, buat/cek Curug yang sudah *Tayang*.
3. **Alur Wisatawan, Top-Up & Booking Online (3:00–5:00):**
   - Daftar/Login **User** (aksen Teal) → tunjukkan Beranda, saldo Rp 0 → coba booking Curug (validasi saldo kurang) → buka **Top-Up** → pilih **QRIS / Bank BCA** + unggah bukti transfer → Admin **ACC Top-Up** → saldo User bertambah real-time → **Daftar Online Curug** (`SC3 #5` harga × pengunjung) → kode tiket `TM-XXXXXX` terbit → kembali ke **Mitra** tunjukkan jumlah pengunjung bertambah, tekan **Check-In**, lalu ajukan **Pencairan Saldo** → Admin **ACC Pencairan**.
4. **Demonstrasi Matematika & Logika SC3 (5:00–8:30):**
   - **Beranda & Jelajah:** Rekomendasi Termurah (`SC3 #10`) & 4 mode Sorting (`SC3 #11`).
   - **Simulasi Biaya & Jarak (SC3):** Pilih GPS/kota awal → Curug tujuan → tunjukkan **Haversine vs OSRM**, **PP ×2**, **BBM per kendaraan (Motor/Mobil/Minibus)**, **ETA**, **Patungan per orang**, **Batas Harian**, dan **Skor Worth It (SAW)**.
   - **My Trip → Itinerary → Budget → Expense:** Tambah jadwal + **Optimasi SC3**, **Kalkulator SC3 (#3, #4, #5)**, catat pengeluaran hingga status berubah **Aman → Hampir Habis ($\ge 80\%$) → Melebihi Anggaran ($>100\%$)** (`SC3 #1, #2, #6, #7, #12`).
5. **Public API, Grafik & PDF (8:30–10:30):**
   - **Peta & Rute** (OSM + Nominatim + OSRM polyline + perbandingan Haversine & `Waktu = Jarak / Kecepatan`).
   - **Cuaca Open-Meteo** (suhu, angin, kelembapan, hujan, 7 hari).
   - **Laporan** (`PieChart`, `BarChart` estimasi vs aktual, dan **Ekspor Laporan PDF**).
6. **Penutup (10:30–11:00):** Tampilkan hasil `flutter test` (`15/15 passed`) dan kesimpulan.
