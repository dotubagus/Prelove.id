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
