# Arsitektur Aplikasi — Prelove.id

## Pola Arsitektur Wajib
Setiap fitur wajib mengikuti alur satu arah:
`Screen (UI) -> Provider (State Management) -> Repository (Supabase / SQLite)`

## Struktur Folder
- `lib/core/`: Konfigurasi `--dart-define` (`env_config.dart`) dan helper SQLite (`local_db_helper.dart`).
- `lib/features/auth_profile/`: Fitur Login, Registrasi, Profil, Alamat GPS, About (Anggota 1).
- `lib/features/catalog/`: Fitur Beranda, Pencarian & Filter, Detail Produk & Wishlist SQLite (Anggota 2).
- `lib/features/transaction/`: Fitur Chat Nego, Keranjang, Checkout & Riwayat Pesanan (Anggota 3).
- `lib/features/seller/`: Fitur Dashboard Toko, Tambah/Edit Produk Kamera+Draft SQLite, Pesanan Masuk & Kurir (Anggota 4).

## Database & Keamanan
- **Cloud (Supabase):** `profiles`, `products`, `cart_items`, `orders`, `chats`, serta Storage bucket `product-images`. Semua tabel mengaktifkan RLS (`supabase/schema.sql`).
- **Lokal (SQLite):** `wishlist_items` dan `product_drafts` (`prelove_local.db`).
- **Rahasia:** `SUPABASE_URL` dan `SUPABASE_ANON_KEY` hanya dimasukkan melalui `--dart-define`.
