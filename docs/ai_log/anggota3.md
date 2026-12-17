# AI Log Interaksi — Anggota 3

- **Nama:** I Kadek Rica Cahyani
- **Peran:** Anggota 3 (`lib/features/transaction/`)

---

## Log 1 — T07: Screen 7 Chat & Tawaran Nego Harga + Notifikasi Lokal
- **Tanggal:** 2026-12-17
- **Task:** `T07` (`lib/features/transaction/`)
- **Prompt:**
  > Baca AGENTS.md, docs/architecture.md, dan docs/tasks.md. Kerjakan task T07 (Screen 7: Chat & Tawaran Nego Harga dari tabel Supabase chats, lengkap dengan kartu ringkasan produk di atas chat, tombol ajukan/setujui tawaran nego, dan notifikasi lokal menggunakan flutter_local_notifications saat tawaran disetujui) hanya di folder lib/features/transaction/ dengan pola Screen -> Provider -> Repository. Sertakan loading, empty state, dan error state. Jangan ubah folder anggota lain atau lib/main.dart, dan catat prompt ini beserta daftar file yang diubah ke docs/ai_log/anggota3.md.
- **Ringkasan Implementasi:**
  - Menerapkan arsitektur satu arah `ChatNegoScreen -> ChatProvider -> ChatRepository + ChatNotificationService` khusus di `lib/features/transaction/`.
  - Menampilkan kartu ringkasan produk (`ProductSummaryCard`) di atas daftar chat (gambar produk, judul, harga asli, badge harga deal jika disetujui, kondisi, kota, status bisa nego, dan tombol ajukan tawaran nego).
  - Mendukung pengiriman pesan chat reguler dan pengajuan tawaran nego harga (bottom sheet dengan pilihan cepat `-5%`, `-10%`, `-15%`, validasi nominal lebih rendah dari harga asli, serta catatan opsional) yang tersimpan ke tabel Supabase `public.chats`.
  - Mendukung persetujuan (`accepted`) dan penolakan (`rejected`) tawaran nego oleh penerima tawaran, serta memicu notifikasi lokal melalui `flutter_local_notifications` saat tawaran disetujui (baik secara langsung maupun melalui pembaruan realtime Supabase).
  - Menyertakan loading state, empty state dengan ajakan mulai chat/nego, error state dengan tombol "Coba Lagi", serta banner error non-fatal untuk aksi kirim/update tanpa menghapus riwayat chat yang sudah termuat.
- **Daftar File yang Dibuat / Diubah:**
  - `lib/features/transaction/models/chat_models.dart` (`OfferStatus`, `ChatProductSummary`, `ChatMessage`, `formatRupiah`)
  - `lib/features/transaction/data/chat_notification_service.dart` (`ChatNotificationService` berbasis `flutter_local_notifications`)
  - `lib/features/transaction/data/chat_repository.dart` (`ChatRepository`, `ChatFailure` untuk query & realtime tabel `chats`, `products`, `profiles`)
  - `lib/features/transaction/providers/chat_provider.dart` (`ChatProvider` berbasis `ChangeNotifier`)
  - `lib/features/transaction/widgets/product_summary_card.dart` (`ProductSummaryCard`)
  - `lib/features/transaction/widgets/chat_message_bubble.dart` (`ChatMessageBubble` untuk bubble teks & kartu tawaran nego)
  - `lib/features/transaction/widgets/offer_input_sheet.dart` (`OfferInputSheet` untuk form pengajuan tawaran nego)
  - `lib/features/transaction/screens/chat_nego_screen.dart` (`ChatNegoScreen` lengkap dengan loading, empty, dan error state)
  - `docs/ai_log/anggota3.md` (pencatatan log interaksi AI T07)
- **Hasil Verifikasi Teknis (Otomatis):**
  - `flutter analyze --no-pub`: `No issues found!`
  - `flutter test --no-pub`: `All tests passed!` (4/4 tes bawaan lulus)
  - Verifikasi widget & provider T07 (loading state, empty state, validasi & pengiriman tawaran nego, error state + retry, serta persetujuan tawaran yang memicu notifikasi lokal & badge deal): 3/3 skenario lulus.

### Verifikasi Mahasiswa

---

## Log 2 — T08: Screen 8 Keranjang Belanja (Checkbox, Pilih Semua, Subtotal, Biaya Layanan, PPN 11%, Total Harga)
- **Tanggal:** 2026-12-17
- **Task:** `T08` (`lib/features/transaction/`)
- **Prompt:**
  > Baca AGENTS.md, docs/architecture.md, dan docs/tasks.md. Kerjakan task T08 (Screen 8: Keranjang Belanja dari tabel Supabase cart_items, lengkap dengan checkbox per barang, checkbox Pilih Semua, serta perhitungan otomatis subtotal, biaya layanan, PPN 11%, dan total harga) hanya di folder lib/features/transaction/ dengan pola Screen -> Provider -> Repository. Sertakan loading, empty state, dan error state. Jangan ubah folder anggota lain atau lib/main.dart, dan catat prompt ini beserta daftar file yang diubah ke docs/ai_log/anggota3.md.
- **Ringkasan Implementasi:**
  - Menerapkan arsitektur satu arah `CartScreen -> CartProvider -> CartRepository` khusus di `lib/features/transaction/`.
  - Membaca dan mengelola data keranjang dari tabel Supabase `public.cart_items` (termasuk join detail `products`, profil penjual, serta dukungan harga hasil nego `agreed_price`) dengan kepatuhan penuh pada RLS dan `EnvConfig`.
  - Menyediakan checkbox per barang (`CartItemCard`), checkbox **Pilih Semua** dengan penghitung item terpilih, stepper ubah jumlah sesuai batas stok, serta fitur hapus per item maupun hapus barang terpilih.
  - Menyediakan panel ringkasan pembayaran otomatis (`CartSummaryPanel`) yang menghitung **Subtotal**, **Biaya Layanan (2%)**, **PPN (11%)**, dan **Total Harga** secara real-time berdasarkan item yang dicentang dan jumlahnya, plus tombol Checkout dengan callback siap sambung ke T09.
  - Menyertakan loading state, empty state, error state dengan tombol "Coba Lagi", serta banner error aksi non-fatal agar daftar keranjang tetap terjaga saat terjadi galat pembaruan.
- **Daftar File yang Dibuat / Diubah:**
  - `lib/features/transaction/models/cart_models.dart` (`CartProduct`, `CartItem`, `CartPriceSummary`)
  - `lib/features/transaction/data/cart_repository.dart` (`CartRepository`, `CartFailure` untuk query/upsert/update/delete `public.cart_items`)
  - `lib/features/transaction/providers/cart_provider.dart` (`CartProvider` berbasis `ChangeNotifier`)
  - `lib/features/transaction/widgets/cart_item_card.dart` (`CartItemCard` dengan checkbox per item, harga nego, stepper jumlah, hapus item)
  - `lib/features/transaction/widgets/cart_summary_panel.dart` (`CartSummaryPanel` untuk rincian subtotal, biaya layanan 2%, PPN 11%, total harga, dan tombol checkout)
  - `lib/features/transaction/screens/cart_screen.dart` (`CartScreen` dengan header Pilih Semua, loading, empty, dan error state)
  - `docs/ai_log/anggota3.md` (penambahan log interaksi AI T08)
- **Hasil Verifikasi Teknis (Otomatis):**
  - `flutter analyze --no-pub`: `No issues found!`
  - `flutter test --no-pub`: `All tests passed!` (10/10 tes bawaan lulus)
  - Verifikasi widget & provider T08 (loading state, empty state, error state + retry, checkbox per barang, checkbox Pilih Semua, stepper jumlah, dan akurasi perhitungan subtotal + biaya layanan 2% + PPN 11% + total harga): 3/3 skenario lulus.

### Verifikasi Mahasiswa

---

## Log 3 — T09: Screen 9 Checkout (Alamat, Kurir JNE/J&T/SiCepat) & Riwayat Pesanan
- **Tanggal:** 2026-12-17
- **Task:** `T09` (`lib/features/transaction/`)
- **Prompt:**
  > Baca AGENTS.md, docs/architecture.md, dan docs/tasks.md. Kerjakan task T09 (Screen 9: Checkout & Riwayat Pesanan, meliputi pilih alamat pengiriman, pilih kurir JNE/J&T/SiCepat, simpan pesanan ke tabel Supabase orders, dan tampilkan tab Riwayat Pesanan dengan status Semua, Belum Bayar, Dikemas, Dikirim, Selesai) hanya di folder lib/features/transaction/ dengan pola Screen -> Provider -> Repository. Sertakan loading, empty state, dan error state. Jangan ubah folder anggota lain atau lib/main.dart, dan catat prompt ini beserta daftar file yang diubah ke docs/ai_log/anggota3.md.
- **Ringkasan Implementasi:**
  - Menerapkan arsitektur satu arah `CheckoutOrderScreen -> CheckoutOrderProvider -> OrderRepository` khusus di `lib/features/transaction/`.
  - Menyediakan 2 tab utama (**Checkout** dan **Riwayat Pesanan**) pada `CheckoutOrderScreen`, dengan perpindahan otomatis ke tab **Riwayat Pesanan** setelah pesanan berhasil dibuat.
  - Pada tab **Checkout**, memuat alamat utama dari `public.profiles` serta mendukung penambahan alamat pengiriman manual lewat bottom sheet, memilih kurir **JNE**, **J&T**, atau **SiCepat** dengan kalkulasi ongkir + subtotal + biaya layanan (2%) + PPN (11%) + total pembayaran secara otomatis, lalu menyimpan pesanan ke tabel Supabase `public.orders` (beserta pembersihan `cart_items` terpilih).
  - Pada tab **Riwayat Pesanan**, menampilkan daftar pesanan dari `public.orders` dengan filter status **Semua**, **Belum Bayar**, **Dikemas**, **Dikirim**, dan **Selesai**, nomor resi, kurir, alamat, total pembayaran, serta aksi pembeli (*Pesanan Diterima* dan *Batalkan*).
  - Menyertakan loading state, empty state (termasuk empty state per filter status), error state dengan tombol "Coba Lagi", dan banner error aksi non-fatal.
- **Daftar File yang Dibuat / Diubah:**
  - `lib/features/transaction/models/order_models.dart` (`OrderStatus`, `OrderStatusFilter`, `CourierOption` JNE/J&T/SiCepat, `ShippingAddressOption`, `CheckoutCostBreakdown`, `OrderRecord`)
  - `lib/features/transaction/data/order_repository.dart` (`OrderRepository`, `OrderFailure` untuk query profil alamat, cart checkout, insert/select/update `public.orders`)
  - `lib/features/transaction/providers/checkout_order_provider.dart` (`CheckoutOrderProvider` berbasis `ChangeNotifier`)
  - `lib/features/transaction/widgets/checkout_tab_view.dart` (`CheckoutTabView` lengkap dengan pilih/tambah alamat, pilih kurir, rincian biaya, tombol buat pesanan, serta loading/empty/error state)
  - `lib/features/transaction/widgets/order_history_tab_view.dart` (`OrderHistoryTabView` lengkap dengan filter status Semua/Belum Bayar/Dikemas/Dikirim/Selesai, kartu riwayat pesanan, serta loading/empty/error state)
  - `lib/features/transaction/screens/checkout_order_screen.dart` (`CheckoutOrderScreen`)
  - `docs/ai_log/anggota3.md` (penambahan log interaksi AI T09)
- **Hasil Verifikasi Teknis (Otomatis):**
  - `flutter analyze --no-pub`: `No issues found!`
  - `flutter test --no-pub`: `All tests passed!` (10/10 tes bawaan lulus)
  - Verifikasi widget & provider T09 (pilih alamat, pilih kurir JNE/J&T/SiCepat, simpan ke `orders`, pindah otomatis ke tab Riwayat Pesanan, loading/error+retry/empty state, filter status Semua/Belum Bayar/Dikemas/Dikirim/Selesai, dan konfirmasi Pesanan Diterima): 2/2 skenario lulus.

### Verifikasi Mahasiswa

---

## Log 4 — T13: Screen 13 Dompet & Mutasi Saldo (Saldo Aktif, Top-Up/Tarik Saldo, Riwayat Mutasi Masuk/Keluar)
- **Tanggal:** 2026-12-18
- **Task:** `T13` (`lib/features/transaction/`)
- **Prompt:**
  > Baca AGENTS.md, docs/architecture.md, dan docs/tasks.md. Kerjakan task T13 (Screen 13: Dompet & Mutasi Saldo, mencakup tampilan saldo aktif, tombol top-up/tarik saldo jika ada di spesifikasi, dan daftar riwayat mutasi masuk/keluar sesuai skema Supabase di docs) hanya di folder lib/features/transaction/ dengan pola Screen -> Provider -> Repository. Sertakan loading, empty state, dan error state. Jangan ubah folder anggota lain atau lib/main.dart, dan catat prompt ini beserta daftar file yang diubah ke docs/ai_log/anggota3.md.
- **Ringkasan Implementasi:**
  - Menerapkan arsitektur satu arah `WalletScreen -> WalletProvider -> WalletRepository` khusus di `lib/features/transaction/`.
  - Memetakan mutasi masuk (penjualan selesai & dana tertahan escrow dari `seller_id`) dan mutasi keluar (pembelian pesanan dari `buyer_id`) secara langsung dari tabel Supabase `public.orders` sesuai RLS di `supabase/schema.sql` dan `EnvConfig`, tanpa mengubah skema database utama.
  - Mendukung fitur **Top-Up Saldo** (pilihan nominal cepat, metode pembayaran, validasi minimal Rp 10.000) dan **Tarik Saldo** (pilihan bank/e-wallet, nomor rekening, nama pemilik, validasi nominal terhadap saldo aktif) yang disimpan lokal via SQLite (`prelove_wallet_local.db`) dan langsung memperbarui saldo aktif serta daftar mutasi.
  - Menyediakan tampilan kartu **Saldo Aktif Dompet** lengkap dengan toggle privasi sembunyikan saldo, info **Dana Tertahan (Escrow)**, ringkasan **Total Masuk** & **Total Keluar**, filter mutasi **Semua / Masuk / Keluar**, serta **loading state**, **empty state**, dan **error state** dengan tombol "Coba Lagi".
- **Daftar File yang Dibuat / Diubah:**
  - `lib/features/transaction/models/wallet_models.dart` (`WalletMutationType`, `WalletMutationCategory`, `WalletMutationFilter`, `WalletMutation`, `WalletSummary`)
  - `lib/features/transaction/data/wallet_repository.dart` (`WalletRepository`, `WalletFailure` untuk query `public.orders` + penyimpanan lokal Top-Up/Tarik Saldo)
  - `lib/features/transaction/providers/wallet_provider.dart` (`WalletProvider` berbasis `ChangeNotifier`)
  - `lib/features/transaction/widgets/wallet_balance_card.dart` (`WalletBalanceCard` untuk kartu saldo aktif, escrow, tombol Top-Up & Tarik Saldo, dan metrik total masuk/keluar)
  - `lib/features/transaction/widgets/wallet_action_sheets.dart` (`TopUpBottomSheet` & `WithdrawBottomSheet`)
  - `lib/features/transaction/widgets/wallet_mutation_tile.dart` (`WalletMutationTile` untuk item mutasi masuk/keluar/escrow)
  - `lib/features/transaction/screens/wallet_screen.dart` (`WalletScreen` lengkap dengan filter Semua/Masuk/Keluar, loading, empty, dan error state)
  - `docs/ai_log/anggota3.md` (penambahan log interaksi AI T13)
- **Hasil Verifikasi Teknis (Otomatis):**
  - `flutter analyze --no-pub`: `No issues found!`
  - `flutter test --no-pub`: `All tests passed!` (10/10 tes bawaan lulus)
  - Verifikasi widget & provider T13 (loading state, empty state, top-up saldo, error state + retry, tampilan saldo aktif & escrow, filter Semua/Masuk/Keluar, serta tarik saldo): 2/2 skenario lulus.

### Verifikasi Mahasiswa