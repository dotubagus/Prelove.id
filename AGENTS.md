# AGENTS.md — Panduan Kerja Proyek Prelove.id

Dokumen ini menjadi acuan bagi seluruh anggota tim dan asisten AI yang bekerja di repositori **Prelove.id**.

## 1. Arsitektur Wajib
Setiap fitur wajib mengikuti alur satu arah:
`Screen (UI) -> Provider (State Management) -> Repository (Supabase / SQLite)`

- **Screen (UI):** Hanya menangani tampilan, input pengguna, validasi ringan, dan memanggil `Provider`. Jangan memanggil `Supabase.instance` atau `LocalDbHelper` langsung dari widget.
- **Provider:** Mengelola state (`loading`, `error`, data) menggunakan `provider` (`ChangeNotifier`) dan berkomunikasi dengan `Repository`.
- **Repository:** Menangani query ke Supabase (PostgreSQL, Auth, Storage) dan SQLite lokal (`lib/core/local_db_helper.dart`).

## 2. Pembagian Folder Kerja
Jangan mengubah file di folder fitur anggota lain tanpa koordinasi:
- `lib/core/`, `docs/`, `supabase/` & `lib/features/auth_profile/`: **Dewa Putu Bagus Mahadinata (Ketua)**
- `lib/features/catalog/`: **I Made Duta Aryawan**
- `lib/features/transaction/`: **I Kadek Rica Cahyani**
- `lib/features/seller/`: **Derren Wardhana**

## 3. Keamanan & Rahasia
- **Dilarang keras** melakukan hardcode `SUPABASE_URL`, `SUPABASE_ANON_KEY`, atau credential lainnya di dalam kode sumber.
- Gunakan `EnvConfig` (`lib/core/env_config.dart`) dan jalankan aplikasi dengan:
  `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
- Semua tabel Supabase (`profiles`, `products`, `cart_items`, `orders`, `chats`) wajib dilindungi Row Level Security (RLS) sesuai `supabase/schema.sql`.

## 4. Aturan Offline & Perangkat
- **SQLite Lokal (`prelove_local.db`):** Gunakan tabel `wishlist_items` untuk wishlist offline dan `product_drafts` untuk menyimpan draft produk saat sinyal terputus.
- **GPS:** Jika izin lokasi ditolak/gagal, aplikasi tidak boleh crash dan harus langsung menyediakan input alamat manual.
- **Kamera & Storage:** Foto produk dan profil diunggah ke Supabase Storage bucket `product-images`; jika offline saat upload produk, simpan path lokal ke `product_drafts`.
- **Notifikasi Lokal:** Gunakan `flutter_local_notifications` untuk status tawaran nego dan pembaruan pesanan.

## 5. Verifikasi Sebelum Commit/Push
- Pastikan `flutter analyze` dan `flutter test` berjalan bersih sebelum merge ke branch utama.
- Catat log interaksi AI penting di `docs/ai_log/`.
