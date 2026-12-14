# TravelMate — Aplikasi Perencanaan Perjalanan Wisata (Flutter + Liquid Glass + Firebase)

Project UAS Semester 3 aplikasi mobile **TravelMate** menggunakan **Flutter**, **Liquid Glass UI (`liquid_glass_widgets`)**, **Firebase (`mobileapp-f1523`)**, **3 Public API nyata** (Open-Meteo, Nominatim, OSRM), **3 Role (`user`, `mitra`, `admin`)**, **Sistem Saldo/Top-Up/Booking/Pencairan**, dan **22 Fitur Matematika & Logika SC3**.

## Dokumentasi Lengkap Laporan UAS
Buka file laporan lengkap (BAB I–VII, 22 fitur rumus SC3 + perhitungan manual, tabel pengujian, dan naskah video demonstrasi) di:
- **[docs/LAPORAN_UAS_TRAVELMATE.pdf](docs/LAPORAN_UAS_TRAVELMATE.pdf)** *(siap cetak / kumpul)*
- **[docs/LAPORAN_UAS_TRAVELMATE.md](docs/LAPORAN_UAS_TRAVELMATE.md)** *(sumber Markdown)*

## 3 Role Pengguna (Tema Deep Teal Terpadu)
1. **`user` (Wisatawan):** Daftar langsung di aplikasi. Fitur: Beranda, Jelajah, Detail Destinasi + Booking Tiket Online, Top-Up Saldo (QRIS/Bank + Bukti Transfer), Simulasi Jarak & BBM (SC3), My Trip, Itinerary + Optimasi SC3, Budget Planner, Expense Tracker, Peta & Rute OSRM, Cuaca Open-Meteo, Laporan Grafik & Ekspor PDF, Profil.
2. **`mitra` (Pengelola Destinasi — Badge MITRA):** Daftar lewat pilihan *Pengelola Wisata* dengan **wajib unggah foto bukti kepemilikan/lokasi real** → menunggu ACC Admin. Fitur: Dashboard Pengunjung & Pendapatan, Kelola Tempat Wisata, Daftar Pengunjung Online + Check-In, Pengajuan Pencairan Saldo (Withdraw).
3. **`admin` (Administrator — Badge ADMIN):** Dibuat aman melalui Firebase Console (tidak ada di form registrasi). Fitur: Dashboard Statistik & Ringkasan Pengguna, CRUD & Publikasi Destinasi/Kategori, ACC Top-Up Saldo User, ACC Akun Mitra, ACC/Refund Pencairan Saldo Mitra, Moderasi Ulasan.

## Cara Menjalankan & Menguji
```powershell
# Jalankan unit test SC3 & widget test (15/15 lulus)
flutter test

# Jalankan aplikasi di perangkat/emulator Android
flutter run

# Deploy ulang Security Rules jika diubah
firebase deploy --only firestore:rules --project mobileapp-f1523
```
