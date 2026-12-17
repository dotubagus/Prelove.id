# Log Interaksi AI — Anggota 4 (Derren Wardhana)

## Task T10: Screen 10 — Dashboard Katalog Toko (CRUD + RLS)

- **Tanggal:** 2026-12-17
- **Branch:** `feat/t10-katalog-toko`
- **Penanggung Jawab:** Derren Wardhana (`lib/features/seller/`)

### Prompt yang Digunakan
> "Baca AGENTS.md, docs/architecture.md, dan docs/tasks.md. Kerjakan task T10 (Screen 10: Dashboard Katalog Toko) hanya di folder lib/features/seller/ dengan pola Screen -> Provider -> Repository. Fitur: menampilkan daftar produk milik seller yang sedang login dari tabel products Supabase (sesuai RLS), ubah status active/inactive, dan tombol hapus produk. Sertakan state loading, empty state, konfirmasi hapus, dan error handling. Jangan ubah folder anggota lain atau lib/main.dart, dan catat prompt ini beserta daftar file yang diubah ke docs/ai_log/anggota4.md."

### Ringkasan Implementasi
- Menerapkan arsitektur satu arah `Screen (UI) -> Provider (ChangeNotifier) -> Repository (Supabase)`.
- **Repository:** Mengambil daftar produk dari tabel `public.products` berdasarkan `auth.currentUser.id` (`seller_id`), mengubah status antara `active` dan `inactive` dengan filter `id` + `seller_id` sesuai RLS, serta menghapus produk milik seller dengan validasi baris terpengaruh dan translasi error (`PostgrestException`, `AuthException`, koneksi/konfigurasi).
- **Provider:** Mengelola state loading, error pemuatan, error aksi per item, daftar produk, filter status (`Semua`, `Aktif`, `Nonaktif`, `Terjual`), ringkasan jumlah per status, dan pelacakan item yang sedang diproses.
- **Screen & Widget:** Menampilkan ringkasan statistik toko, filter chip status, loading state, error state (termasuk tombol *Coba Lagi*), empty state (kosong keseluruhan maupun kosong pada filter), toggle status `active`/`inactive`, dan tombol hapus dengan dialog konfirmasi hapus.

### Daftar File yang Dibuat / Diubah
1. `lib/features/seller/models/seller_product.dart` — Model `SellerProduct` dan enum `SellerProductStatus` sesuai skema `public.products`.
2. `lib/features/seller/repositories/seller_product_repository.dart` — Kontrak `SellerProductRepository` dan implementasi `SupabaseSellerProductRepository` (CRUD + RLS).
3. `lib/features/seller/providers/seller_catalog_provider.dart` — `SellerCatalogProvider` (`ChangeNotifier`) untuk state management katalog toko.
4. `lib/features/seller/widgets/seller_product_card.dart` — Komponen kartu produk toko dengan badge status, switch `Aktif`/`Nonaktif`, dan tombol `Hapus`.
5. `lib/features/seller/screens/seller_catalog_screen.dart` — `SellerCatalogScreen` (Screen 10: Dashboard Katalog Toko).
6. `docs/ai_log/anggota4.md` — Catatan prompt dan daftar file yang diubah untuk task T10.

### Hasil Verifikasi
- `flutter analyze lib/features/seller`: 0 error, 0 warning (hanya 2 info `deprecated_member_use` untuk `package:flutter/material.dart` yang sama dengan seluruh file UI lain di repositori).
- `flutter test`: Seluruh test pada `test/widget_test.dart` lulus (`All tests passed!`).

---

## Task T11: Screen 11 — Form Tambah/Edit Produk (Kamera/Galeri + Storage + Draft SQLite)

- **Tanggal/Waktu:** 2026-12-17 23:30 WITA
- **Penanggung Jawab:** Derren Wardhana (`lib/features/seller/`)

### Prompt yang Digunakan
> Baca AGENTS.md, docs/PRD.md, docs/architecture.md, docs/tasks.md, supabase/schema.sql, lib/core/local_db_helper.dart, dan seluruh file yang sudah ada di lib/features/seller/ (hasil T10).
>
> Kerjakan task T11 (Screen 11: Form Tambah/Edit Produk dengan Kamera/Galeri, Upload Supabase Storage, dan Draft SQLite Otomatis saat Offline) HANYA di dalam folder lib/features/seller/ dengan arsitektur satu arah:
> Screen -> Provider -> Repository.
>
> Aturan Isolasi & Dependensi:
> - Jangan ubah lib/main.dart, lib/core/, pubspec.yaml, folder android/ios/web, atau folder fitur anggota lain.
> - Jika ada konfigurasi izin kamera/galeri Android/iOS yang perlu dicek tim saat integrasi, cukup tuliskan sebagai catatan di akhir jawaban (jangan ubah file native).
> - Jangan menambah package baru; gunakan package yang sudah tersedia (provider, supabase_flutter, sqflite, image_picker).
>
> Spesifikasi Teknis T11:
> 1. Model & Draft Lokal (ProductDraft sesuai kolom tabel product_drafts tanpa stock/status; gunakan ulang SellerProduct).
> 2. Repository (uploadProductImage ke bucket product-images via uploadBinary + getPublicUrl, createProduct & updateProduct patuh RLS, CRUD product_drafts via LocalDbHelper + error handling lengkap).
> 3. Keamanan Lintas Platform Web & Android (tanpa dart:io, pakai XFile + Uint8List + Image.memory, sqflite dibungkus !kIsWeb dengan fallback in-memory di Web).
> 4. Provider (ChangeNotifier dengan auto-save draft saat gagal jaringan/timeout di mode Tambah, retryDraft, dan simpan draft manual).
> 5. UI Screen (SellerProductFormScreen mode Tambah/Edit, bottom sheet Kamera/Galeri, validasi field, panel Draft Tersimpan Offline, integrasi tombol Tambah/Edit di SellerCatalogScreen).
> 6. Dokumentasi AI Log & Verifikasi (append ke docs/ai_log/anggota4.md, jalankan flutter analyze lib/features/seller dan flutter test).

### Daftar File yang Dibuat / Diubah (T11)
1. `lib/features/seller/models/product_draft.dart` — Model `ProductDraft` sesuai kolom tabel `product_drafts` (`id`, `title`, `description`, `category`, `condition`, `price`, `is_negotiable`, `city`, `local_image_path`, `created_at`) serta konstanta & normalisasi kategori/kondisi.
2. `lib/features/seller/repositories/seller_product_repository.dart` — Menambahkan flag `isNetworkError` dan `isAuthError` pada `SellerRepositoryException`.
3. `lib/features/seller/repositories/seller_product_form_repository.dart` — `SellerProductFormRepository` dan `SupabaseSellerProductFormRepository` untuk upload `uploadBinary` ke bucket `product-images`, `createProduct`/`updateProduct` patuh RLS, dan CRUD `product_drafts` (`!kIsWeb` SQLite, `kIsWeb` fallback in-memory).
4. `lib/features/seller/providers/seller_product_form_provider.dart` — `SellerProductFormProvider` (`ChangeNotifier`) dengan auto-save draft saat error jaringan/timeout, simpan draft manual, `retryDraft`, dan `deleteDraft`.
5. `lib/features/seller/widgets/seller_draft_section.dart` — Panel **Draft Tersimpan (Offline)** dengan empty state, catatan mode Web, tombol **Kirim Ulang**, **Muat ke Form**, dan **Hapus Draft** (dengan konfirmasi).
6. `lib/features/seller/screens/seller_product_form_screen.dart` — `SellerProductFormScreen` (mode Tambah & Edit Produk, picker Kamera/Galeri via `XFile` + `Image.memory`, validasi lengkap).
7. `lib/features/seller/widgets/seller_product_card.dart` — Menambahkan callback opsional `onEditTap` untuk tombol **Edit**.
8. `lib/features/seller/screens/seller_catalog_screen.dart` — Integrasi navigasi ke `SellerProductFormScreen` untuk tombol **Tambah Produk** dan **Edit**.
9. `docs/ai_log/anggota4.md` — Menambahkan log interaksi AI untuk task T11 (append).

---

## Task T12: Screen 12 — Pesanan Masuk, Input Nomor Resi, & Pengaturan Kurir Toko & Mode Liburan

- **Tanggal/Waktu:** 2026-12-17 23:48 WITA
- **Penanggung Jawab:** Derren Wardhana (`lib/features/seller/`)

### Prompt yang Digunakan
> Baca AGENTS.md, docs/PRD.md, docs/architecture.md, docs/tasks.md, supabase/schema.sql, lib/core/local_db_helper.dart, dan seluruh file yang sudah ada di lib/features/seller/ (hasil T10 & T11).
>
> Kerjakan task T12 (Screen 12: Pesanan Masuk, Input Nomor Resi, serta Pengaturan Kurir Toko & Mode Liburan) HANYA di dalam folder lib/features/seller/ dengan arsitektur satu arah:
> Screen -> Provider -> Repository.
>
> Aturan Isolasi & Dependensi:
> - Jangan ubah lib/main.dart, lib/core/, supabase/schema.sql, pubspec.yaml, folder android/ios/web, atau folder fitur anggota lain.
> - Jangan menambah package baru (tidak ada shared_preferences). Gunakan hanya package yang sudah tersedia (provider, supabase_flutter, sqflite, flutter/foundation.dart).
> - Jangan membuat asumsi kolom baru di tabel profiles/orders Supabase yang tidak ada di supabase/schema.sql.
>
> Spesifikasi Teknis T12:
> 1. Model Data (`SellerOrder` sesuai kolom `public.orders` + lookup `productTitle`/`productImageUrl`/`buyerName` + format Rupiah/tanggal tanpa `intl`; `SellerStoreSettings` untuk `JNE`, `J&T`, `SiCepat`, `isVacationMode`, `vacationNote`).
> 2. Repository (`SellerOrderRepository` & `SupabaseSellerOrderRepository` untuk `fetchIncomingOrders` aman dari ambiguitas FK `profiles`, `markOrderAsPacked`, `submitTrackingAndShip` patuh RLS, serta penyimpanan pengaturan kurir & Mode Liburan via lazy table SQLite `seller_store_settings` dibungkus `!kIsWeb` dan fallback in-memory di Web).
> 3. Provider (`SellerOrdersProvider` dengan filter status, ringkasan hitungan, validasi minimal 1 kurir aktif, validasi nomor resi min 5 karakter, dan update reaktif).
> 4. UI Screen & Widget (`SellerOrderCard`, `StoreCourierSettingsPanel`/`StoreCourierSettingsSheet`, `SellerOrdersScreen` dengan TabBar `Pesanan Masuk` dan `Kurir & Toko`, dialog konfirmasi kemas, modal form input resi, serta akses dari `SellerCatalogScreen`).
> 5. Dokumentasi AI Log & Verifikasi (append ke `docs/ai_log/anggota4.md`, jalankan `flutter analyze lib/features/seller` dan `flutter test`).

### Daftar File yang Dibuat / Diubah (T12)
1. `lib/features/seller/models/seller_order.dart` — Enum `SellerOrderStatus` dan model `SellerOrder` sesuai skema `public.orders` beserta formatter Rupiah dan tanggal tanpa `intl`.
2. `lib/features/seller/models/store_settings.dart` — Model `SellerStoreSettings` dan daftar kurir resmi (`JNE`, `J&T`, `SiCepat`).
3. `lib/features/seller/repositories/seller_order_repository.dart` — `SellerOrderRepository` dan `SupabaseSellerOrderRepository` (query `orders` + RLS + fallback lookup `products`/`profiles`, serta pengaturan lokal `seller_store_settings` dengan guard `!kIsWeb` dan fallback in-memory untuk Web).
4. `lib/features/seller/providers/seller_orders_provider.dart` — `SellerOrdersProvider` (`ChangeNotifier`) untuk manajemen state pesanan masuk, validasi bisnis kurir & resi, serta pengaturan toko.
5. `lib/features/seller/widgets/seller_order_card.dart` — Kartu pesanan masuk dengan badge status, info produk/pembeli/alamat, nomor resi, dan tombol aksi kontekstual (`Kemas Pesanan`, `Input Resi & Kirim`, `Ubah Resi`).
6. `lib/features/seller/widgets/store_courier_settings_sheet.dart` — `StoreCourierSettingsPanel` dan `StoreCourierSettingsSheet` untuk pengaturan Mode Liburan, catatan liburan, serta toggle kurir (`JNE`, `J&T`, `SiCepat`).
7. `lib/features/seller/screens/seller_orders_screen.dart` — `SellerOrdersScreen` dengan `TabBar` (`Pesanan Masuk` & `Kurir & Toko`), banner Mode Liburan, ringkasan status, filter chip, dialog konfirmasi kemas, modal form input resi, loading/empty/error state, dan pull-to-refresh.
8. `lib/features/seller/screens/seller_catalog_screen.dart` — Menambahkan tombol akses `Pesanan Masuk & Kurir` pada `AppBar` menuju `SellerOrdersScreen`.
9. `docs/ai_log/anggota4.md` — Menambahkan log interaksi AI untuk task T12 (append).

### Hasil Verifikasi (T12)
- `flutter analyze lib/features/seller`: 0 error, 0 warning (hanya 7 info `deprecated_member_use` untuk `package:flutter/material.dart` pada file UI yang konsisten dengan seluruh file UI lain di repositori).
- `flutter test`: Seluruh 10 skenario test pada `test/widget_test.dart` lulus (`All tests passed!`).
