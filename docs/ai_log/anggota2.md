# Log Interaksi AI — Anggota 2 (I Made Duta Aryawan)

## Task T04 — Screen 4: Beranda & Katalog Terbaru
- **Tanggal:** 2026-12-17
- **Folder Kerja:** `lib/features/catalog/`

### Prompt
> Baca AGENTS.md, docs/architecture.md, docs/tasks.md, dan supabase/schema.sql. Kerjakan task T04 (Screen 4: Beranda & Katalog Terbaru) HANYA di folder lib/features/catalog/ dengan pola Screen -> Provider -> Repository. Buat ProductModel, CatalogRepository (ambil data produk aktif dari tabel Supabase products), CatalogProvider, dan HomeCatalogScreen berisi header/search bar (yang nanti mengarah ke T05), banner Prelove.id, 6 kategori fashion (Pakaian Pria, Pakaian Wanita, Sneaker & Sepatu, Tas & Dompet, Jaket & Outer, Aksesoris), serta grid katalog produk (foto, badge Bisa Nego, judul, harga Rupiah, kondisi, kota). Wajib ada indikator loading, empty state, dan error state yang ramah pengguna. Jangan ubah lib/main.dart atau folder anggota lain. Setelah selesai, catat prompt ini dan daftar file yang diubah ke docs/ai_log/anggota2.md.

### Ringkasan Perubahan
Mengimplementasikan fitur **Beranda & Katalog Terbaru (T04)** mengikuti arsitektur satu arah `Screen -> Provider -> Repository` tanpa mengubah `lib/main.dart` maupun folder fitur anggota lain:
1. `ProductModel` sesuai skema tabel `public.products` di `supabase/schema.sql`, dilengkapi helper format Rupiah (`formatRupiah`) dan definisi 6 kategori fashion (`catalogCategories`).
2. `CatalogRepository` untuk mengambil produk berstatus `active` dari Supabase `products` (diurutkan terbaru berdasarkan `created_at`), dengan pengecekan `EnvConfig.isConfigured` dan penanganan error ramah pengguna (`CatalogRepositoryException`).
3. `CatalogProvider` (`ChangeNotifier`) untuk mengelola state `initial`, `loading`, `loaded`, `error`, daftar produk, dan filter kategori.
4. `CatalogProductCard` dan `HomeCatalogScreen` yang memuat header + search bar (siap dihubungkan ke T05 via callback `onSearchTap`), banner Prelove.id (menggunakan ulang `HeroBanner`), strip 6 kategori fashion, grid katalog 2 kolom, pull-to-refresh, serta indikator loading, empty state, dan error state yang ramah pengguna.

### Daftar File yang Dibuat / Diubah
- `lib/features/catalog/models/product_model.dart` (baru)
- `lib/features/catalog/repositories/catalog_repository.dart` (baru)
- `lib/features/catalog/providers/catalog_provider.dart` (baru)
- `lib/features/catalog/widgets/catalog_product_card.dart` (baru)
- `lib/features/catalog/screens/home_catalog_screen.dart` (baru)
- `docs/ai_log/anggota2.md` (baru)

---

## Task T05 — Screen 5: Pencarian & Filter Katalog
- **Tanggal:** 2026-12-17
- **Folder Kerja:** `lib/features/catalog/`

### Prompt
> Baca AGENTS.md, docs/architecture.md, docs/tasks.md, dan supabase/schema.sql. Kerjakan task T05 (Screen 5: Pencarian & Filter Katalog) HANYA di folder lib/features/catalog/ dengan pola Screen -> Provider -> Repository (lanjutkan CatalogRepository dan CatalogProvider yang sudah ada). Buat SearchFilterScreen sesuai rancangan Prelove.id berisi: kolom pencarian kata kunci, filter Kategori (Semua Kategori, Pakaian Pria, Pakaian Wanita, Sneaker & Sepatu, Tas & Dompet, Jaket & Outer, Aksesoris), filter Kondisi (Semua Kondisi, Baru, Like New, Baik), urutan Urutkan (Terbaru, Termurah, Termahal), rentang harga Min–Max (Rupiah), dan tombol Reset Semua Filter. Hubungkan juga navigasi dari kolom search/kategori di HomeCatalogScreen ke SearchFilterScreen. Wajib sertakan validasi input angka harga, indikator loading, tampilan hasil kosong (empty state), dan pesan error ramah pengguna. Jangan ubah lib/main.dart atau folder anggota lain. Setelah selesai, catat prompt ini dan daftar file yang diubah ke docs/ai_log/anggota2.md

### Ringkasan Perubahan
Melanjutkan fitur katalog pada `lib/features/catalog/` untuk **Pencarian & Filter Katalog (T05)** dengan pola `Screen -> Provider -> Repository`:
1. Menambahkan `CatalogSortOption` (`Terbaru`, `Termurah`, `Termahal`), konstanta `catalogConditions` (`Baru`, `Like New`, `Baik`), dan helper `findCatalogCategoryById` pada `product_model.dart`.
2. Menambahkan `searchProducts(...)` pada `CatalogRepository` untuk menyaring produk aktif dari Supabase `products` berdasarkan kata kunci (judul, deskripsi, kota), kategori, kondisi, rentang harga (`minPrice`–`maxPrice`), dan urutan, lengkap dengan sanitasi nilai filter PostgREST dan penanganan error ramah pengguna.
3. Menambahkan state serta aksi pencarian dan filter pada `CatalogProvider` (`prepareSearch`, `applySearchFilters`, `executeSearch`, `resetAllFilters`, `activeFilterCount`, serta proteksi race condition menggunakan token request).
4. Membuat `SearchFilterScreen` berisi kolom pencarian kata kunci, filter Kategori, filter Kondisi, pilihan Urutkan, input rentang harga Min–Max (Rupiah) dengan validasi angka & `Min <= Max`, tombol `Reset Semua Filter`, pull-to-refresh, indikator loading, empty state, dan error state ramah pengguna.
5. Menghubungkan navigasi dari search bar dan 6 kategori di `HomeCatalogScreen` menuju `SearchFilterScreen` dengan meneruskan instance `CatalogProvider` yang sama.

### Daftar File yang Dibuat / Diubah
- `lib/features/catalog/models/product_model.dart` (diubah)
- `lib/features/catalog/repositories/catalog_repository.dart` (diubah)
- `lib/features/catalog/providers/catalog_provider.dart` (diubah)
- `lib/features/catalog/screens/search_filter_screen.dart` (baru)
- `lib/features/catalog/screens/home_catalog_screen.dart` (diubah)
- `docs/ai_log/anggota2.md` (diubah)

---

## Task T06 — Screen 6: Detail Produk & Wishlist Offline SQLite
- **Tanggal:** 2026-12-17
- **Folder Kerja:** `lib/features/catalog/`

### Prompt
> Baca AGENTS.md, docs/architecture.md, docs/tasks.md, lib/core/local_db_helper.dart, dan supabase/schema.sql. Kerjakan task T06 (Screen 6: Detail Produk & Wishlist Offline SQLite) HANYA di folder lib/features/catalog/ dengan pola Screen -> Provider -> Repository (lanjutkan CatalogRepository dan CatalogProvider yang sudah ada). Buat: (1) ProductDetailScreen yang menampilkan foto produk, judul, harga Rupiah, badge Bisa Nego, kondisi, kategori, kota, stok, deskripsi, tombol Wishlist (ikon hati) yang menyimpan/menghapus data ke tabel wishlist_items di SQLite lokal lewat LocalDbHelper, serta tombol Chat Nego dan Tambah ke Keranjang (beri callback opsional / pesan snackbar sementara agar tidak bergantung pada folder transaction); (2) WishlistScreen (Barang Disukai) yang membaca daftar barang dari tabel wishlist_items SQLite lokal sehingga tetap bisa dibuka saat offline, lengkap dengan empty state 'Belum ada barang disukai' dan tombol hapus wishlist. Hubungkan klik kartu produk di HomeCatalogScreen dan SearchFilterScreen ke ProductDetailScreen, serta ikon hati/wishlist ke WishlistScreen. Wajib ada indikator loading, empty state, dan pesan error. Jangan ubah lib/main.dart atau folder anggota lain. Setelah selesai, catat prompt ini dan daftar file yang diubah ke docs/ai_log/anggota2.md

### Ringkasan Perubahan
Melanjutkan fitur katalog pada `lib/features/catalog/` untuk **Detail Produk & Wishlist Offline SQLite (T06)** dengan pola `Screen -> Provider -> Repository` (akses `LocalDbHelper` dilakukan sepenuhnya di `CatalogRepository`, bukan di widget):
1. Menambahkan `WishlistItemModel` pada `product_model.dart` sesuai skema tabel SQLite `wishlist_items`, lengkap dengan `fromMap`, `fromProduct`, `toMap`, `formattedPrice`, dan `toFallbackProduct()` agar detail tetap dapat dibuka saat offline.
2. Melanjutkan `CatalogRepository` dengan `fetchProductById` (Supabase `products`) serta operasi CRUD SQLite lokal via `LocalDbHelper`: `fetchWishlistItems`, `isInWishlist`, `addToWishlist`, dan `removeFromWishlist`.
3. Melanjutkan `CatalogProvider` dengan state dan aksi detail produk (`loadProductDetail`, `refreshProductDetail`) serta wishlist offline (`loadWishlist`, `toggleWishlist`, `removeWishlistItem`, `isWishlisted`, `wishlistCount`).
4. Membuat `ProductDetailScreen` yang menampilkan foto produk, judul, harga Rupiah, badge `Bisa Nego`, kondisi, kategori, kota, stok, deskripsi, tombol Wishlist (ikon hati), tombol `Chat Nego` dan `Tambah ke Keranjang` (callback opsional / SnackBar sementara), serta state loading, empty, dan error.
5. Membuat `WishlistScreen` (`Barang Disukai`) yang membaca data dari tabel `wishlist_items` SQLite lokal sehingga tetap bisa dibuka saat offline, lengkap dengan banner info offline, empty state `'Belum ada barang disukai'`, tombol hapus wishlist, serta state loading dan error.
6. Menghubungkan klik kartu produk di `HomeCatalogScreen` dan `SearchFilterScreen` ke `ProductDetailScreen`, serta ikon hati/wishlist (dengan badge jumlah) di header `HomeCatalogScreen` ke `WishlistScreen`.

### Daftar File yang Dibuat / Diubah
- `lib/features/catalog/models/product_model.dart` (diubah)
- `lib/features/catalog/repositories/catalog_repository.dart` (diubah)
- `lib/features/catalog/providers/catalog_provider.dart` (diubah)
- `lib/features/catalog/screens/product_detail_screen.dart` (baru)
- `lib/features/catalog/screens/wishlist_screen.dart` (baru)
- `lib/features/catalog/screens/home_catalog_screen.dart` (diubah)
- `lib/features/catalog/screens/search_filter_screen.dart` (diubah)
- `docs/ai_log/anggota2.md` (diubah)

---

## Task T15 — Screen 15: Dasbor Admin & Kelola Produk Pasar
- **Tanggal:** 2026-12-17
- **Folder Kerja:** `lib/features/catalog/`

### Prompt
> Baca AGENTS.md, docs/architecture.md, docs/tasks.md, dan supabase/schema.sql. Kerjakan task T15 (Screen 15: Dasbor Admin & Kelola Produk Pasar) HANYA di folder lib/features/catalog/ dengan pola Screen -> Provider -> Repository (lanjutkan CatalogRepository dan buat AdminCatalogProvider serta AdminDashboardScreen). Buat tampilan dengan 2 tab sesuai desain Prelove.id: (1) Tab Dasbor Analitik: 4 kartu statistik (Total User Aktif dari profiles, Total Produk Aktif dari products, Total Transaksi & Pendapatan Platform dari orders) ditambah daftar 10 Transaksi Terbaru (No. Order, Total Harga, Status); (2) Tab Kelola Produk Pasar: kolom pencarian nama produk, filter Kategori, filter Status (active, sold, inactive), daftar semua produk beserta nama kategori, harga, badge status, dan tombol aksi Nonaktifkan/Aktifkan serta Hapus (dengan dialog konfirmasi sebelum hapus). Wajib ada pengecekan role admin, indikator loading, empty state, dan pesan error ramah pengguna. Jangan ubah lib/main.dart atau folder anggota lain. Setelah selesai, catat prompt ini dan daftar file yang diubah ke docs/ai_log/anggota2.md

### Ringkasan Perubahan
Mengimplementasikan **Dasbor Admin & Kelola Produk Pasar (T15)** di `lib/features/catalog/` mengikuti pola `Screen -> Provider -> Repository` tanpa mengubah `lib/main.dart`, `supabase/schema.sql`, maupun folder anggota lain:
1. Membuat `admin_dashboard_models.dart` berisi `AdminDashboardStats`, `AdminRecentOrder`, `AdminDashboardData`, `catalogProductStatuses`, serta helper label status (`formatProductStatusLabel` dan `formatOrderStatusLabel`).
2. Melanjutkan `CatalogRepository` dengan `isCurrentUserAdmin`, `fetchAdminDashboardData` (menghitung total user `profiles`, produk aktif `products`, total transaksi & pendapatan platform `orders`, serta 10 transaksi terbaru), `fetchAllProductsForAdmin`, `updateProductStatus`, dan `deleteProduct`.
3. Membuat `AdminCatalogProvider` (`ChangeNotifier`) untuk mengelola pengecekan role admin, state Tab Dasbor Analitik, state Tab Kelola Produk Pasar, filter pencarian/kategori/status, proteksi *race condition*, serta aksi *toggle* status dan hapus produk.
4. Membuat `AdminDashboardScreen` dengan 2 tab: **Dasbor Analitik** (4 kartu statistik + 10 transaksi terbaru) dan **Kelola Produk Pasar** (pencarian nama produk, filter kategori, filter status `active`/`sold`/`inactive`, daftar produk beserta kategori, harga, badge status, tombol `Nonaktifkan`/`Aktifkan`, dan tombol `Hapus` dengan dialog konfirmasi), lengkap dengan pengecekan role admin (`Akses Khusus Admin`), indikator loading, empty state, dan error state ramah pengguna.

### Daftar File yang Dibuat / Diubah
- `lib/features/catalog/models/admin_dashboard_models.dart` (baru)
- `lib/features/catalog/repositories/catalog_repository.dart` (diubah)
- `lib/features/catalog/providers/admin_catalog_provider.dart` (baru)
- `lib/features/catalog/screens/admin_dashboard_screen.dart` (baru)
- `docs/ai_log/anggota2.md` (diubah)
