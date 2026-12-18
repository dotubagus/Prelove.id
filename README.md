# Prelove.id — Marketplace Fashion Preloved (Flutter & Supabase)

**Prelove.id** adalah aplikasi mobile C2C (*Consumer-to-Consumer*) untuk jual-beli pakaian dan aksesori fashion *preloved* yang dibangun menggunakan **Flutter**, **Supabase** (Auth, PostgreSQL + RLS, Storage, Realtime), **SQLite lokal**, serta integrasi **Midtrans** dan **RajaOngkir (Komerce)**.

---

## Tim Pengembang & Pembagian Tugas

| No | Nama | NIM | Folder Kerja | Modul & Screen |
| :--- | :--- | :--- | :--- | :--- |
| 1 | **Dewa Putu Bagus Mahadinata** *(Ketua)* | `2415051023` | `lib/core/`, `lib/features/auth_profile/`, `docs/`, `supabase/` | Setup proyek & schema RLS (`T00`), Login (`T01`), Registrasi (`T02`), Profil, Pengaturan Profil & Sandi, Alamat Pengiriman GPS + Manual, Hapus Akun, About Tim (`T03`), Integrasi Navigasi & Revisi (`T16`) |
| 2 | **I Made Duta Aryawan** | `2415051044` | `lib/features/catalog/` | Beranda & Katalog Terbaru (`T04`), Pencarian & Filter Pop-up (`T05`), Detail Produk, Halaman Profil Toko Publik, Ulasan & Wishlist Offline SQLite (`T06`), Dasbor Admin (`T15`) |
| 3 | **I Kadek Rica Cahyani** | `2415051026` | `lib/features/transaction/` | Chat & Tawaran Nego Harga + Notifikasi (`T07`), Keranjang Belanja (`T08`), Checkout RajaOngkir & Midtrans + Riwayat Pesanan & Pembatalan Refund Otomatis (`T09`), Dompet User & Seller (`T13`), Pusat Notifikasi In-App |
| 4 | **Derren Wardhana** | `2415051073` | `lib/features/seller/` | Dashboard Katalog Toko (`T10`), Tambah/Edit Produk Kamera + Storage + Draft SQLite (`T11`), Pesanan Masuk, Input Resi, Pembatalan Pesanan & Pengaturan Kurir Toko (`T12`), Pengajuan Verifikasi Seller (`T14`) |

---

## Arsitektur & Struktur Proyek

Setiap fitur menerapkan alur satu arah:

`Screen (UI) -> Provider (ChangeNotifier) -> Repository (Supabase / SQLite)`

```text
lib/
├── core/
│   ├── env_config.dart          # Pembacaan konfigurasi aman via --dart-define
│   └── local_db_helper.dart     # SQLite lokal (wishlist, draft produk, status baca chat)
├── features/
│   ├── auth_profile/            # Login, Registrasi, Profil, Pengaturan Akun, Alamat GPS
│   ├── catalog/                 # Beranda, Pencarian & Filter Pop-up, Detail, Wishlist, Profil Toko, Ulasan, Admin
│   ├── seller/                  # Katalog Toko, Form Produk Kamera+Draft, Pesanan Masuk, Verifikasi Seller
│   └── transaction/             # Chat Nego, Keranjang, Checkout (RajaOngkir & Midtrans), Wallet, Notifikasi
├── models/
├── screens/                     # MainNavigationShell & HomeScreen
└── widgets/                     # HeroBanner, HowItWorksSheet, PreloveLogo, dll.
```

---

## Fitur Utama yang Sudah Terimplementasi

### 1. Autentikasi, Profil & Keamanan
- **Login & Registrasi** berbasis Supabase Auth + pembuatan profil otomatis di `public.profiles`.
- **Pengaturan Profil & Kata Sandi** pada halaman terpisah (foto profil kamera/galeri ke Supabase Storage bucket `product-images`, nama, username, nomor HP, ubah kata sandi).
- **Alamat Pengiriman (GPS + Manual):** Deteksi kota & alamat otomatis via `geolocator` + `geocoding` dengan fallback pilihan kota/input manual jika izin ditolak.
- **Hapus Akun Permanen** melalui RPC `delete_own_account()`.

### 2. Katalog, Pencarian, Toko Publik & Ulasan
- **Beranda Katalog & Panduan Cara Kerja:** Grid produk aktif real-time, badge **Nego Deal** khusus untuk pembeli yang tawaran negonya disetujui penjual, serta modal panduan **Cara kerjanya**.
- **Pencarian & Filter Pop-up:** Filter kategori, kondisi, rentang harga, dan urutan melalui modal bottom sheet.
- **Wishlist Offline (SQLite):** Menyimpan barang favorit secara lokal pada tabel `wishlist_items`.
- **Halaman Profil Toko Publik & Ulasan:** Menampilkan etalase produk penjual, badge terverifikasi, rata-rata rating, serta ulasan bintang 1–5 dari pembeli setelah pesanan selesai.

### 3. Chat Nego, Keranjang, Checkout & Dompet
- **Chat & Tawaran Nego Harga:** Penjual dan pembeli dapat bernegosiasi real-time; terdapat notifikasi lokal, badge pesan belum dibaca yang tersimpan di SQLite, tombol **Tambahkan ke Keranjang** langsung dari chat yang disetujui, serta proteksi agar produk terjual otomatis padam.
- **Keranjang Belanja:** Perhitungan otomatis subtotal, biaya layanan (2%), dan PPN (11%), badge jumlah item, serta pembersihan otomatis item yang sudah terjual.
- **Checkout & Ongkir:** Perhitungan ongkos kirim via **RajaOngkir (Komerce)** dengan fallback aman, serta pembayaran via **Midtrans** (Sandbox Core API `/v2/charge` + simulator) maupun saldo **Dompet User**.
- **Pembatalan Pesanan & Pengembalian Dana Otomatis:** Pembatalan pesanan oleh pembeli maupun penjual otomatis mengembalikan stok produk, me-reset harga nego lama, dan mengembalikan dana ke **Dompet User** pembeli.
- **Dompet User & Dompet Seller:** Terpisah berdasarkan role akun (akun `user` hanya melihat **Dompet User / PrelovePay**; akun `seller`/`admin` dapat melihat **Dompet Seller** hasil penjualan dan menarik saldo ke rekening bank dengan potongan biaya admin bank).
- **Pusat Notifikasi In-App:** Lonceng notifikasi di Beranda untuk memantau pembaruan pesanan, refund dompet, dan verifikasi.

### 4. Fitur Penjual & Dasbor Admin
- **Pengajuan Verifikasi Seller:** Input nama toko, NIK/NPWP, dan foto KTP yang dikirim ke Admin untuk persetujuan role `seller`.
- **Manajemen Toko (CRUD + RLS):** Tambah/edit/hapus produk dengan kamera, otomatis memakai kota dari profil penjual, dan menyimpan draft ke SQLite (`product_drafts`) saat offline.
- **Pesanan Masuk & Kurir Toko:** Kemas pesanan, input/ubah nomor resi, batalkan pesanan, serta atur kurir dan mode liburan toko.
- **Dasbor Admin:** Ringkasan metrik platform, grafik tren transaksi, kelola produk (termasuk status terjual otomatis), kelola/blokir user, verifikasi pengajuan seller (lihat nama toko, NPWP/NIK, foto KTP, setujui/tolak), dan keuangan platform (biaya layanan + PPN).

---

## Persiapan Database (Supabase)

1. Buat proyek di [Supabase](https://supabase.com/).
2. Jalankan seluruh isi script [`supabase/schema.sql`](supabase/schema.sql) pada **Supabase SQL Editor** untuk menyiapkan tabel (`profiles`, `products`, `cart_items`, `orders`, `chats`, `reviews`, `notifications`, `wallet_mutations`), policy **Row Level Security (RLS)**, storage bucket `product-images`, trigger sinkronisasi stok (`trg_orders_sync_product_stock`), serta fungsi `is_admin()` dan `delete_own_account()`.
3. Aktifkan **Realtime** pada tabel `products`, `orders`, `profiles`, dan `chats` di menu **Database -> Replication** Supabase.

---

## Cara Menjalankan Aplikasi

Kunci API tidak disimpan di dalam kode sumber. Jalankan aplikasi menggunakan `--dart-define`:

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=YOUR_SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY --dart-define=MIDTRANS_CLIENT_KEY=YOUR_MIDTRANS_CLIENT_KEY --dart-define=MIDTRANS_SERVER_KEY=YOUR_MIDTRANS_SERVER_KEY --dart-define=RAJAONGKIR_API_KEY=YOUR_RAJAONGKIR_API_KEY
```

### Verifikasi Kualitas Kode & Pengujian

```powershell
flutter analyze
flutter test
```
