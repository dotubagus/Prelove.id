# PRD — Prelove.id (Marketplace Fashion Preloved)

## 1. Masalah Nyata & Solusi
Banyak pakaian dan aksesori layak pakai menumpuk di lemari, sementara jual-beli barang preloved lewat grup pesan sering tidak terstruktur (harga, kondisi, lokasi, dan status barang tenggelam). **Prelove.id** menyediakan aplikasi mobile C2C terstruktur dengan katalog, filter, chat negosiasi harga, keranjang, checkout, serta manajemen toko penjual.

## 2. Pengguna Sasaran & Peran
- **Pembeli (User):** Mencari barang preloved, menyaring katalog, menyimpan wishlist offline, menawar harga lewat chat, dan melakukan checkout.
- **Penjual (Seller):** Mengunggah barang preloved dengan foto kamera, menyimpan draft offline saat sinyal putus, menyetujui tawaran nego, dan memproses pesanan masuk beserta nomor resi.

## 3. Fitur Perangkat & Database
- **Supabase (Auth, PostgreSQL + RLS, Storage):** Autentikasi, data relasional, penyimpanan foto produk, dan keamanan akses berbasis pemilik data.
- **Kamera:** Pengambilan foto produk preloved dan foto profil sebelum diunggah ke Supabase Storage.
- **GPS:** Deteksi otomatis kota/alamat pengiriman dengan fallback input manual jika izin lokasi ditolak.
- **SQLite Lokal:** Penyimpanan Wishlist offline dan Draft Produk lokal saat koneksi internet terputus.
- **Notifikasi Lokal:** Peringatan saat tawaran nego disetujui atau status pesanan berubah.

## 4. User Stories Utama
- **US-1:** Sebagai pengguna, saya bisa mendaftar, login, mengelola profil, mengatur alamat via GPS/manual, dan melihat halaman About tim.
- **US-2:** Sebagai pembeli, saya bisa menjelajahi katalog, memfilter berdasarkan kategori/kondisi/harga, dan menyimpan wishlist ke SQLite lokal.
- **US-3:** Sebagai pembeli, saya bisa mengirim tawaran nego lewat chat, memasukkan barang ke keranjang, dan melakukan checkout dengan rincian biaya otomatis.
- **US-4:** Sebagai penjual, saya bisa menambah/mengedit/menghapus produk milik saya sendiri (dilindungi RLS) menggunakan kamera, dengan draft otomatis ke SQLite jika offline.
- **US-5:** Sebagai penjual, saya bisa melihat pesanan masuk, memperbarui nomor resi, dan mengatur kurir toko.

## 5. Aturan Kasus Khusus
- **Sinyal terputus saat upload produk:** Data dan path foto lokal disimpan ke tabel `product_drafts` (SQLite) dan menampilkan tombol "Kirim Ulang" saat online.
- **Izin GPS ditolak:** Aplikasi tidak crash dan langsung menampilkan dropdown/form pilih alamat manual.
- **Keamanan data (RLS):** Pengguna dilarang mengedit atau menghapus produk milik penjual lain di level database.
