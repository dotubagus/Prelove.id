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
