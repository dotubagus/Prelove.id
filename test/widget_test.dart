import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:preloveid/features/auth_profile/data/auth_repository.dart';
import 'package:preloveid/features/auth_profile/data/profile_repository.dart';
import 'package:preloveid/features/auth_profile/models/user_profile.dart';
import 'package:preloveid/features/auth_profile/providers/auth_provider.dart';
import 'package:preloveid/features/auth_profile/providers/profile_provider.dart';
import 'package:preloveid/features/auth_profile/screens/login_screen.dart';
import 'package:preloveid/features/auth_profile/screens/profile_screen.dart';
import 'package:preloveid/features/auth_profile/screens/register_screen.dart';
import 'package:preloveid/features/catalog/models/admin_dashboard_models.dart';
import 'package:preloveid/features/catalog/models/product_model.dart';
import 'package:preloveid/features/catalog/providers/admin_catalog_provider.dart';
import 'package:preloveid/features/catalog/providers/catalog_provider.dart';
import 'package:preloveid/features/catalog/repositories/catalog_repository.dart';
import 'package:preloveid/features/catalog/widgets/catalog_product_card.dart';
import 'package:preloveid/features/catalog/screens/admin_dashboard_screen.dart';
import 'package:preloveid/features/catalog/screens/home_catalog_screen.dart';
import 'package:preloveid/features/catalog/screens/product_detail_screen.dart';
import 'package:preloveid/features/seller/models/product_draft.dart';
import 'package:preloveid/features/seller/models/seller_product.dart';
import 'package:preloveid/features/seller/providers/seller_product_form_provider.dart';
import 'package:preloveid/features/seller/repositories/seller_product_form_repository.dart';
import 'package:preloveid/features/seller/screens/seller_product_form_screen.dart';
import 'package:preloveid/features/transaction/data/chat_repository.dart';
import 'package:preloveid/features/transaction/data/midtrans_payment_service.dart';
import 'package:preloveid/features/transaction/data/rajaongkir_shipping_service.dart';
import 'package:preloveid/features/transaction/data/wallet_repository.dart';
import 'package:preloveid/features/transaction/models/chat_models.dart';
import 'package:preloveid/features/transaction/models/order_models.dart';
import 'package:preloveid/features/transaction/models/wallet_models.dart';
import 'package:preloveid/features/transaction/providers/chat_provider.dart';
import 'package:preloveid/features/transaction/providers/wallet_provider.dart';
import 'package:preloveid/features/transaction/screens/chat_nego_screen.dart';
import 'package:preloveid/features/transaction/screens/wallet_screen.dart';
import 'package:preloveid/features/transaction/widgets/midtrans_payment_sheet.dart';
import 'package:preloveid/main.dart';
import 'package:preloveid/screens/home_screen.dart';
import 'package:preloveid/screens/main_navigation_shell.dart';
import 'package:preloveid/widgets/prelove_header.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({
    this.activeSession = false,
    this.completer,
  });

  bool activeSession;
  final Completer<User>? completer;

  @override
  bool get hasActiveSession => activeSession;

  @override
  User? get currentUser => activeSession
      ? const User(
          id: 'user-1',
          appMetadata: {},
          userMetadata: {},
          aud: 'authenticated',
          createdAt: '2026-01-01T00:00:00Z',
        )
      : null;

  @override
  Future<void> signOut() async {
    activeSession = false;
  }

  @override
  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (completer != null) {
      return completer!.future;
    }
    activeSession = true;
    return const User(
      id: 'user-1',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: '2026-01-01T00:00:00Z',
    );
  }

  @override
  Future<User> registerWithEmail({
    required String email,
    required String password,
    required String fullName,
    String? username,
    String? phone,
    String? address,
    String? city,
  }) async {
    if (completer != null) {
      return completer!.future;
    }
    activeSession = true;
    return const User(
      id: 'user-2',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: '2026-01-01T00:00:00Z',
    );
  }
}

class _FakeProfileRepository extends ProfileRepository {
  _FakeProfileRepository({
    this.failInitialLoad = false,
    this.locationSuccess = false,
    String role = 'user',
  }) : _profile = UserProfile(
          id: 'user-1',
          fullName: 'Dewa Putu Bagus',
          email: 'bagus@gmail.com',
          city: 'DENPASAR',
          address: 'Jl. Merdeka No. 1',
          role: role,
        );

  bool failInitialLoad;
  final bool locationSuccess;

  UserProfile _profile;

  set currentProfile(UserProfile value) => _profile = value;

  @override
  Future<UserProfile> fetchCurrentProfile() async {
    if (failInitialLoad) {
      throw const AuthFailure(
        'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
      );
    }
    return _profile;
  }

  @override
  Future<UserProfile> saveProfile({
    required String fullName,
    String? username,
    String? phone,
    String? city,
    String? address,
    String? avatarUrl,
  }) async {
    _profile = _profile.copyWith(
      fullName: fullName,
      username: username,
      phone: phone,
      city: city,
      address: address,
      avatarUrl: avatarUrl,
    );
    return _profile;
  }

  @override
  Future<UserProfile?> pickAndUploadAvatar({
    required ImageSource source,
    required String fallbackFullName,
  }) async {
    _profile = _profile.copyWith(
      avatarUrl: 'https://example.com/avatars/user-1/avatar.jpg',
    );
    return _profile;
  }

  @override
  Future<LocationLookupResult> detectCurrentLocation() async {
    if (locationSuccess) {
      return const LocationLookupResult(
        city: 'Singaraja',
        address: 'Jl. Udayana No. 11, Banyuasri, Buleleng',
        latitude: -8.112,
        longitude: 115.088,
      );
    }
    return const LocationLookupResult(
      errorMessage:
          'Izin lokasi ditolak. Silakan isi kota dan alamat pengiriman secara manual.',
    );
  }
}

class _FakeSellerProductFormRepository implements SellerProductFormRepository {
  @override
  Future<SellerProduct> createProduct({
    required String title,
    String? description,
    required String category,
    required String condition,
    required int price,
    required bool isNegotiable,
    required String city,
    String? imageUrl,
    required int stock,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteDraft(int draftId) async {}

  @override
  Future<List<ProductDraft>> getDrafts() async => const [];

  @override
  Future<DraftImagePayload?> readDraftImage(ProductDraft draft) async => null;

  @override
  Future<ProductDraft> saveDraft(
    ProductDraft draft, {
    DraftImagePayload? webImagePayload,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<SellerProduct> updateProduct({
    required String productId,
    required String title,
    String? description,
    required String category,
    required String condition,
    required int price,
    required bool isNegotiable,
    required String city,
    String? imageUrl,
    required int stock,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<String> uploadProductImage({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) {
    throw UnimplementedError();
  }
}

class _FakeCatalogRepository extends CatalogRepository {
  @override
  Future<bool> isInWishlist(String productId) async => false;

  @override
  Future<bool> isCurrentUserAdmin() async => true;

  @override
  Future<AdminDashboardData> fetchAdminDashboardData() async {
    return AdminDashboardData(
      stats: const AdminDashboardStats(
        totalUsers: 4,
        totalActiveProducts: 6,
        todayTransactions: 1,
        totalTransactions: 3,
        platformRevenue: 114870,
        totalServiceFee: 14870,
        totalTaxAmount: 100000,
      ),
      recentOrders: const [],
      dailyTrends: const [
        AdminDailyTrend(
          dateKey: '2026-12-17',
          transactionCount: 1,
          platformRevenue: 114870,
        ),
      ],
      financeEntries: const [
        AdminPlatformFinanceEntry(
          orderId: 'ord-1',
          invoiceCode: 'PRV-1001',
          buyerName: 'Bagus',
          sellerName: 'Rica',
          subtotal: 500000,
          serviceFee: 14870,
          taxAmount: 100000,
          totalAmount: 614870,
          status: 'packed',
        ),
      ],
    );
  }

  @override
  Future<List<ProductModel>> fetchAllProductsForAdmin({
    String? query,
    String? categoryId,
    String? status,
  }) async =>
      const [];

  @override
  Future<List<AdminUserRecord>> fetchAllUsersForAdmin() async => const [
        AdminUserRecord(
          id: 'user-2',
          fullName: 'I Kadek Rica Cahyani',
          city: 'GIANYAR',
          role: 'user',
          sellerVerificationStatus: 'pending',
          sellerStoreName: 'Rica Preloved',
          sellerNpwpNik: '5108••••••••0001',
        ),
        AdminUserRecord(
          id: 'user-3',
          fullName: 'User Belum Ajukan',
          city: 'DENPASAR',
          role: 'user',
          sellerVerificationStatus: 'none',
        ),
      ];
}

class _FakeWalletRepository extends WalletRepository {
  _FakeWalletRepository({required this.mutations});

  final List<WalletMutation> mutations;

  @override
  Future<WalletSummary> fetchWalletSummary() async {
    return WalletSummary.fromMutations(mutations);
  }
}

class _FakeChatRepository extends ChatRepository {
  _FakeChatRepository({
    this.threads = const [],
    this.acceptedOfferPrice,
  });

  final List<ChatThreadSummary> threads;
  final int? acceptedOfferPrice;

  @override
  String? get currentUserId => 'user-1';

  @override
  Future<int?> fetchAcceptedOfferPriceForProduct(String productId) async =>
      acceptedOfferPrice;

  @override
  Future<List<ChatThreadSummary>> fetchChatThreads() async => threads;

  @override
  Future<List<ChatMessage>> fetchMessages({
    required String productId,
    required String counterpartId,
  }) async =>
      const [];
}

void main() {
  testWidgets('Menampilkan LoginScreen saat belum ada sesi dan validasi form',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      PreloveApp(
        authProvider: AuthProvider(repository: _FakeAuthRepository()),
      ),
    );

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('prelove.id'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);

    // Validasi kosong
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pump();
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);

    // Validasi format email & panjang password minimal 6 karakter
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'email-tidak-valid',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      '12345',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pump();
    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(find.text('Password minimal 6 karakter'), findsOneWidget);
  });

  testWidgets('Menampilkan loading lalu pesan error ramah saat login gagal',
      (WidgetTester tester) async {
    final completer = Completer<User>();
    await tester.pumpWidget(
      PreloveApp(
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(completer: completer),
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'user@prelove.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pump();

    // Tombol nonaktif dan loading tampil saat proses login
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);
    expect(find.text('Memproses...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Selesaikan dengan error ramah
    completer.completeError(
      const AuthFailure('Email atau password salah. Periksa kembali data Anda.'),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Email atau password salah. Periksa kembali data Anda.'),
      findsOneWidget,
    );
  });

  testWidgets('Berhasil login mengarahkan ke MainNavigationShell',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
        autoLoadCatalog: false,
        authProvider: AuthProvider(repository: _FakeAuthRepository()),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'user@prelove.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(MainNavigationShell), findsOneWidget);
  });

  testWidgets('Role seller menampilkan 5 tab termasuk Toko Saya di MainNavigationShell',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
        autoLoadCatalog: false,
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(activeSession: true),
        ),
        profileProvider: ProfileProvider(
          repository: _FakeProfileRepository(role: 'seller'),
        ),
        chatProvider: ChatProvider(repository: _FakeChatRepository()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(MainNavigationShell), findsOneWidget);
    expect(find.byType(HomeCatalogScreen), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Keranjang'), findsOneWidget);
    expect(find.text('Toko Saya'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.text('Chat & Tawaran Nego'), findsOneWidget);
  });

  testWidgets('Role user biasa menyembunyikan tab Toko Saya dan menu seller',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
        autoLoadCatalog: false,
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(activeSession: true),
        ),
        profileProvider: ProfileProvider(
          repository: _FakeProfileRepository(role: 'user'),
        ),
        chatProvider: ChatProvider(repository: _FakeChatRepository()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Toko Saya'), findsNothing);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Barang Toko'), findsNothing);
    expect(find.text('Ajukan Verifikasi Seller'), findsOneWidget);
  });

  testWidgets('Navigasi Login <-> Registrasi dan validasi RegisterScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      PreloveApp(
        authProvider: AuthProvider(repository: _FakeAuthRepository()),
      ),
    );

    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);

    // Validasi input wajib & konfirmasi password
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Daftar'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Daftar'));
    await tester.pump();
    expect(find.text('Nama lengkap wajib diisi'), findsOneWidget);
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    expect(find.text('Konfirmasi password wajib diisi'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password *'),
      'password123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Konfirmasi Password *'),
      'beda123',
    );
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Daftar'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Daftar'));
    await tester.pump();
    expect(find.text('Konfirmasi password tidak cocok'), findsOneWidget);

    // Kembali ke LoginScreen
    await tester.ensureVisible(find.widgetWithText(TextButton, 'Masuk'));
    await tester.tap(find.widgetWithText(TextButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets(
      'RegisterScreen menampilkan loading dan error email sudah terdaftar',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final completer = Completer<User>();
    await tester.pumpWidget(
      PreloveApp(
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(completer: completer),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(TextButton, 'Daftar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Lengkap *'),
      'Dewa Putu Bagus',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email *'),
      'bagus@gmail.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password *'),
      'bagus123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Konfirmasi Password *'),
      'bagus123',
    );

    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Daftar'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Daftar'));
    await tester.pump();

    expect(find.text('Mendaftar...'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);

    completer.completeError(
      const AuthFailure(
        'Email sudah terdaftar. Silakan masuk atau gunakan email lain.',
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Email sudah terdaftar. Silakan masuk atau gunakan email lain.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Berhasil registrasi mengarahkan ke MainNavigationShell',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
        autoLoadCatalog: false,
        authProvider: AuthProvider(repository: _FakeAuthRepository()),
      ),
    );
    await tester.tap(find.widgetWithText(TextButton, 'Daftar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Lengkap *'),
      'Dewa Putu Bagus',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email *'),
      'baru@gmail.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password *'),
      'bagus123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Konfirmasi Password *'),
      'bagus123',
    );

    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Daftar'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Daftar'));
    await tester.pumpAndSettle();

    expect(find.byType(MainNavigationShell), findsOneWidget);
  });

  testWidgets('Tombol Masuk dan Daftar di HomeScreen membuka Login dan Register',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(repository: _FakeAuthRepository()),
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(PreloveHeader), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    Navigator.of(tester.element(find.byType(LoginScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);
  });

  testWidgets(
      'Tab Profil menampilkan ProfileScreen, fallback GPS manual, About Tim, dan logout',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
        autoLoadCatalog: false,
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(activeSession: true),
        ),
        profileProvider: ProfileProvider(
          repository: _FakeProfileRepository(),
        ),
        chatProvider: ChatProvider(repository: _FakeChatRepository()),
      ),
    );

    // Buka tab "Profil"
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('bagus@gmail.com'), findsWidgets);
    expect(find.text('Dompet & Saldo Prelove'), findsOneWidget);
    expect(find.text('Isi / Kelola'), findsOneWidget);
    expect(find.text('Dasbor Admin'), findsNothing);
    expect(find.text('Pengaturan Profil Akun'), findsNothing);
    expect(find.text('Ubah Kata Sandi'), findsNothing);
    expect(find.text('Tentang Tim Prelove.id'), findsOneWidget);
    expect(find.textContaining('2415051023'), findsOneWidget);
    expect(find.textContaining('2415051044'), findsOneWidget);
    expect(find.textContaining('2415051026'), findsOneWidget);
    expect(find.textContaining('2415051073'), findsOneWidget);

    // Buka Pengaturan Profil (halaman baru)
    await tester.ensureVisible(find.text('Pengaturan Profil'));
    await tester.tap(find.text('Pengaturan Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan Profil Akun'), findsOneWidget);
    expect(find.text('Ubah Kata Sandi'), findsOneWidget);

    // Ganti foto menampilkan pilihan Kamera & Galeri
    await tester.ensureVisible(find.text('Pilih Foto Baru'));
    await tester.tap(find.text('Pilih Foto Baru'));
    await tester.pumpAndSettle();
    expect(find.text('Ambil Foto dari Kamera'), findsOneWidget);
    expect(find.text('Pilih dari Galeri'), findsOneWidget);
    Navigator.of(tester.element(find.text('Pilih dari Galeri'))).pop();
    await tester.pumpAndSettle();

    // Kembali ke Profil lalu buka Alamat Pengiriman (halaman baru)
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Alamat Pengiriman'));
    await tester.tap(find.text('Alamat Pengiriman'));
    await tester.pumpAndSettle();

    // GPS ditolak tidak crash dan tampilkan fallback manual
    await tester.ensureVisible(find.text('Gunakan lokasi saya'));
    await tester.tap(find.text('Gunakan lokasi saya'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Izin lokasi ditolak. Silakan isi kota dan alamat pengiriman secara manual.',
      ),
      findsOneWidget,
    );

    // Simpan perubahan profil & alamat manual
    await tester.ensureVisible(
      find.widgetWithText(TextFormField, 'Kota / Kabupaten'),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kota / Kabupaten'),
      'BULELENG',
    );
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Simpan Perubahan'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Perubahan'));
    await tester.pumpAndSettle();
    expect(
      find.text('Profil dan alamat pengiriman berhasil disimpan.'),
      findsOneWidget,
    );

    // Kembali ke Profil, tutup snackbar lalu logout mengarahkan kembali ke LoginScreen
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
        .hideCurrentSnackBar();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Keluar dari Akun'));
    await tester.tap(find.text('Keluar dari Akun'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Menu Dasbor Admin tampil khusus untuk user ber-role admin',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
        autoLoadCatalog: false,
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(activeSession: true),
        ),
        profileProvider: ProfileProvider(
          repository: _FakeProfileRepository(role: 'admin'),
        ),
        adminCatalogProvider: AdminCatalogProvider(
          repository: _FakeCatalogRepository(),
        ),
        chatProvider: ChatProvider(repository: _FakeChatRepository()),
      ),
    );
    await tester.pumpAndSettle();

    // Admin otomatis masuk ke AdminDashboardScreen, dan bisa klik Lihat Toko
    expect(find.byType(AdminDashboardScreen), findsOneWidget);
    await tester.tap(find.text('Lihat Toko'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dasbor Admin'));
    expect(find.text('Dasbor Admin'), findsOneWidget);
  });

  testWidgets(
      'ProfileScreen mengisi kota/alamat dari GPS+Geocoding dan menangani gagal koneksi',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeProfileRepository(
      failInitialLoad: true,
      locationSuccess: true,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(
              repository: _FakeAuthRepository(activeSession: true),
            ),
          ),
          ChangeNotifierProvider<ProfileProvider>(
            create: (_) => ProfileProvider(repository: repo),
          ),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Gagal koneksi awal menampilkan pesan + tombol Coba Lagi
    expect(find.text('Coba Lagi'), findsOneWidget);
    repo.failInitialLoad = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    // Buka Alamat Pengiriman dari Akun Saya
    await tester.ensureVisible(find.text('Alamat Pengiriman'));
    await tester.tap(find.text('Alamat Pengiriman'));
    await tester.pumpAndSettle();

    expect(find.text('Gunakan lokasi saya'), findsOneWidget);
    await tester.ensureVisible(find.text('Gunakan lokasi saya'));
    await tester.tap(find.text('Gunakan lokasi saya'));
    await tester.pumpAndSettle();

    expect(find.text('Singaraja'), findsOneWidget);
    expect(
      find.text('Jl. Udayana No. 11, Banyuasri, Buleleng'),
      findsOneWidget,
    );
  });

  testWidgets('Ganti akun dari Bagus ke Rica memperbarui data di ProfileScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final profileRepo = _FakeProfileRepository();
    await tester.pumpWidget(
      PreloveApp(
        autoLoadCatalog: false,
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(activeSession: true),
        ),
        profileProvider: ProfileProvider(repository: profileRepo),
      ),
    );

    // 1. Akun pertama (Bagus)
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Dewa Putu Bagus'), findsWidgets);
    expect(find.text('bagus@gmail.com'), findsWidgets);

    // 2. Logout dan ganti ke data akun kedua (Rica)
    await tester.ensureVisible(find.text('Keluar dari Akun'));
    await tester.tap(find.text('Keluar dari Akun'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    profileRepo.currentProfile = const UserProfile(
      id: 'user-2',
      fullName: 'I Kadek Rica Cahyani',
      email: 'rica@gmail.com',
      city: 'GIANYAR',
      address: 'Jl. Raya Ubud No. 5',
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'rica@gmail.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'rica123',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();

    // 3. Buka Profil lagi — harus menampilkan data Rica, bukan Bagus
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('I Kadek Rica Cahyani'), findsWidgets);
    expect(find.text('rica@gmail.com'), findsWidgets);
    await tester.ensureVisible(find.text('Alamat Pengiriman'));
    await tester.tap(find.text('Alamat Pengiriman'));
    await tester.pumpAndSettle();
    expect(find.text('GIANYAR'), findsWidgets);
    expect(find.text('bagus@gmail.com'), findsNothing);
  });

  testWidgets(
      'Tambah produk otomatis memakai kota penjual dari Profil tanpa input manual kota',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final profileProvider = ProfileProvider(
      repository: _FakeProfileRepository(),
    );
    await profileProvider.loadProfile();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProfileProvider>.value(value: profileProvider),
        ],
        child: MaterialApp(
          home: SellerProductFormScreen(
            provider: SellerProductFormProvider(
              repository: _FakeSellerProductFormRepository(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kota / Lokasi *'), findsNothing);
    expect(find.text('Lokasi Penjual'), findsOneWidget);
    expect(find.text('DENPASAR'), findsOneWidget);
    expect(
      find.text('Otomatis mengikuti lokasi akun penjual di Profil'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Penjual tidak bisa menego atau tambah keranjang produk yang dijual sendiri',
      (WidgetTester tester) async {
    const ownProduct = ProductModel(
      id: 'prod-1',
      sellerId: 'user-1',
      title: 'Jaket Denim Preloved',
      category: 'Jaket & Outer',
      condition: 'Like New',
      price: 150000,
      isNegotiable: true,
      city: 'DENPASAR',
      stock: 1,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(
              repository: _FakeAuthRepository(activeSession: true),
            ),
          ),
          ChangeNotifierProvider<CatalogProvider>(
            create: (_) => CatalogProvider(repository: _FakeCatalogRepository()),
          ),
        ],
        child: const MaterialApp(
          home: ProductDetailScreen(product: ownProduct),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chat Nego'), findsNothing);
    expect(find.text('Tambah ke Keranjang'), findsNothing);
    expect(
      find.text(
        'Ini produk yang Anda jual. Anda tidak dapat menego atau memasukkannya ke keranjang.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'Pembeli bukan penjual bisa membuka Chat Nego dari ProductDetailScreen',
      (WidgetTester tester) async {
    const otherSellerProduct = ProductModel(
      id: 'prod-2',
      sellerId: 'seller-99',
      title: 'Tas Vintage Chanel',
      category: 'Tas & Dompet',
      condition: 'Like New',
      price: 950000,
      isNegotiable: true,
      city: 'BULELENG',
      stock: 1,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(
              repository: _FakeAuthRepository(activeSession: true),
            ),
          ),
          ChangeNotifierProvider<CatalogProvider>(
            create: (_) => CatalogProvider(repository: _FakeCatalogRepository()),
          ),
          ChangeNotifierProvider<ChatProvider>(
            create: (_) => ChatProvider(repository: _FakeChatRepository()),
          ),
        ],
        child: const MaterialApp(
          home: ProductDetailScreen(product: otherSellerProduct),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chat Nego'), findsOneWidget);
    expect(find.text('Tambah ke Keranjang'), findsOneWidget);

    await tester.tap(find.text('Chat Nego'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatNegoScreen), findsOneWidget);
  });

  testWidgets(
      'Tab Chat menampilkan daftar chat/tawaran nego masuk ke seller dan membuka ChatNegoScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final incomingThreads = [
      ChatThreadSummary(
        productId: 'prod-1',
        counterpartId: 'buyer-2',
        counterpartName: 'I Kadek Rica Cahyani',
        productTitle: 'Jaket Denim Preloved',
        productPrice: 150000,
        sellerId: 'user-1',
        lastMessage: 'Boleh nego 120rb kak?',
        lastOfferPrice: 120000,
        lastOfferStatus: OfferStatus.pending,
        lastMessageAt: DateTime(2026, 12, 18, 1, 15),
        isLastSenderMe: false,
      ),
    ];

    await tester.pumpWidget(
      PreloveApp(
        autoLoadCatalog: false,
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(activeSession: true),
        ),
        profileProvider: ProfileProvider(
          repository: _FakeProfileRepository(),
        ),
        chatProvider: ChatProvider(
          repository: _FakeChatRepository(threads: incomingThreads),
        ),
      ),
    );

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();

    expect(find.text('I Kadek Rica Cahyani'), findsOneWidget);
    expect(find.text('Jaket Denim Preloved'), findsOneWidget);
    expect(find.text('Tawaran nego: Rp 120.000'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);

    await tester.tap(find.text('I Kadek Rica Cahyani'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatNegoScreen), findsOneWidget);
  });

  testWidgets(
      'Harga nego disetujui hanya tampil untuk user yang nego, user lain melihat harga normal',
      (WidgetTester tester) async {
    const product = ProductModel(
      id: 'prod-2',
      sellerId: 'seller-99',
      title: 'Tas Vintage Chanel',
      category: 'Tas & Dompet',
      condition: 'Like New',
      price: 950000,
      isNegotiable: true,
      city: 'BULELENG',
      stock: 1,
    );

    // 1. User yang tawaran negonya disetujui melihat harga nego (Rp 700.000)
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(
              repository: _FakeAuthRepository(activeSession: true),
            ),
          ),
          ChangeNotifierProvider<CatalogProvider>(
            create: (_) => CatalogProvider(repository: _FakeCatalogRepository()),
          ),
          ChangeNotifierProvider<ChatProvider>(
            create: (_) => ChatProvider(
              repository: _FakeChatRepository(acceptedOfferPrice: 700000),
            ),
          ),
        ],
        child: const MaterialApp(
          home: ProductDetailScreen(
            key: ValueKey('other-user'),
            product: product,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rp 700.000'), findsOneWidget);
    expect(find.text('Harga Nego Disetujui'), findsOneWidget);
    expect(find.text('Rp 950.000'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());

    // 2. User lain yang tidak nego tetap melihat harga normal (Rp 950.000)
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(
              repository: _FakeAuthRepository(activeSession: true),
            ),
          ),
          ChangeNotifierProvider<CatalogProvider>(
            create: (_) => CatalogProvider(repository: _FakeCatalogRepository()),
          ),
          ChangeNotifierProvider<ChatProvider>(
            create: (_) => ChatProvider(
              repository: _FakeChatRepository(acceptedOfferPrice: null),
            ),
          ),
        ],
        child: const MaterialApp(
          home: ProductDetailScreen(
            key: ValueKey('other-user'),
            product: product,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rp 700.000'), findsNothing);
    expect(find.text('Harga Nego Disetujui'), findsNothing);
    expect(find.text('Rp 950.000'), findsOneWidget);
  });

  test('RajaOngkirShippingService menghitung ongkir Komerce dan fallback aman',
      () async {
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/destination/domestic-destination')) {
        final search = request.url.queryParameters['search'] ?? '';
        final id = search == 'DENPASAR' ? 114 : 501;
        return http.Response(
          jsonEncode({
            'data': [
              {'id': id, 'label': search},
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/calculate/domestic-cost')) {
        return http.Response(
          jsonEncode({
            'data': [
              {
                'code': 'jne',
                'name': 'Jalur Nugraha Ekakurir (JNE)',
                'service': 'REG',
                'cost': 24000,
                'etd': '2-3',
              },
              {
                'code': 'sicepat',
                'name': 'SiCepat Express',
                'service': 'REG',
                'cost': 19000,
                'etd': '1-2',
              },
            ],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final service = RajaOngkirShippingService(
      httpClient: mockClient,
      apiKeyOverride: 'test-rajaongkir-key',
    );
    final liveResult = await service.calculateShippingRates(
      originCity: 'DENPASAR',
      destinationCity: 'SINGARAJA',
    );

    expect(liveResult.isLiveRate, isTrue);
    expect(liveResult.couriers.length, 2);
    expect(liveResult.couriers.first.code, 'JNE');
    expect(liveResult.couriers.first.cost, 24000);
    expect(liveResult.couriers.last.cost, 19000);

    // Tanpa API key -> fallback ke tarif standar tanpa error
    final fallbackService = RajaOngkirShippingService(
      httpClient: mockClient,
      apiKeyOverride: '',
    );
    final fallbackResult = await fallbackService.calculateShippingRates(
      originCity: 'DENPASAR',
      destinationCity: 'SINGARAJA',
    );
    expect(fallbackResult.isLiveRate, isFalse);
    expect(fallbackResult.couriers, CourierOption.defaults);
  });

  testWidgets('MidtransPaymentSheet menampilkan channel & mengembalikan hasil',
      (WidgetTester tester) async {
    MidtransPaymentResult? captured;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  captured = await MidtransPaymentSheet.show(
                    context,
                    title: 'Pembayaran Checkout',
                    orderId: 'PRELOVE-12345',
                    amount: 175000,
                  );
                },
                child: const Text('Buka Midtrans'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Midtrans'));
    await tester.pumpAndSettle();

    expect(find.text('MIDTRANS'), findsOneWidget);
    expect(find.text('Rp 175.000'), findsOneWidget);
    expect(find.text('BCA Virtual Account'), findsOneWidget);

    await tester.tap(find.text('BCA Virtual Account'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Buat Tagihan Midtrans'));
    await tester.tap(find.text('Buat Tagihan Midtrans'));
    await tester.pumpAndSettle();

    expect(find.text('MENUNGGU PEMBAYARAN'), findsOneWidget);

    await tester.ensureVisible(find.text('Bayar Sekarang (Simulasi Midtrans)'));
    await tester.tap(find.text('Bayar Sekarang (Simulasi Midtrans)'));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.orderId, 'PRELOVE-12345');
    expect(captured!.amount, 175000);
    expect(captured!.channel, MidtransChannel.bcaVa);
    expect(captured!.transactionStatus, 'settlement');
  });

  testWidgets('AdminDashboardScreen menampilkan 5 menu lengkap dan keuangan platform',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AdminCatalogProvider>(
        create: (_) => AdminCatalogProvider(repository: _FakeCatalogRepository()),
        child: const MaterialApp(home: AdminDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dasbor Utama'), findsOneWidget);
    expect(find.text('Kelola Produk'), findsOneWidget);
    expect(find.text('Kelola User'), findsOneWidget);
    expect(find.text('Verifikasi Seller'), findsOneWidget);
    expect(find.text('Keuangan Platform'), findsOneWidget);
    expect(find.text('Rp 114.870'), findsOneWidget);

    await tester.ensureVisible(find.text('Verifikasi Seller'));
    await tester.tap(find.text('Verifikasi Seller'));
    await tester.pumpAndSettle();
    expect(find.text('I Kadek Rica Cahyani'), findsOneWidget);
    expect(find.text('Nama Toko: Rica Preloved'), findsOneWidget);
    expect(find.text('NPWP / NIK: 5108••••••••0001'), findsOneWidget);
    expect(find.text('User Belum Ajukan'), findsNothing);
    expect(find.text('Setujui Jadi Seller'), findsOneWidget);

    await tester.ensureVisible(find.text('Keuangan Platform'));
    await tester.tap(find.text('Keuangan Platform'));
    await tester.pumpAndSettle();
    expect(find.text('PRV-1001'), findsOneWidget);
    expect(find.text('+Rp 114.870'), findsOneWidget);
  });

  testWidgets('Login dengan akun admin langsung masuk ke AdminDashboardScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
        autoLoadCatalog: false,
        authProvider: AuthProvider(repository: _FakeAuthRepository()),
        profileProvider: ProfileProvider(
          repository: _FakeProfileRepository(role: 'admin'),
        ),
        adminCatalogProvider: AdminCatalogProvider(
          repository: _FakeCatalogRepository(),
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'admin@prelove.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'admin123',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminDashboardScreen), findsOneWidget);
    expect(find.text('Dasbor Utama'), findsOneWidget);
  });

  test('Dompet User terpisah dari Dompet Seller dan penarikan kena potongan bank',
      () {
    final now = DateTime(2026, 12, 18, 3, 0);
    final summary = WalletSummary.fromMutations([
      WalletMutation(
        id: 'topup-1',
        title: 'Top-Up Saldo (Dompet User)',
        subtitle: 'Midtrans',
        referenceCode: 'TOPUP-1',
        amount: 200000,
        type: WalletMutationType.credit,
        category: WalletMutationCategory.topUp,
        statusLabel: 'Berhasil',
        createdAt: now,
        scope: WalletScope.user,
      ),
      WalletMutation(
        id: 'pay-1',
        title: 'Bayar Checkout (Dompet User)',
        subtitle: 'Jaket Denim',
        referenceCode: 'INV-1',
        amount: 75000,
        type: WalletMutationType.debit,
        category: WalletMutationCategory.purchasePayment,
        statusLabel: 'Dibayar Dompet',
        createdAt: now,
        scope: WalletScope.user,
        paidWithWallet: true,
      ),
      WalletMutation(
        id: 'sell-1',
        title: 'Penjualan: Tas Vintage',
        subtitle: 'Barang diterima pembeli',
        referenceCode: 'INV-2',
        amount: 300000,
        type: WalletMutationType.credit,
        category: WalletMutationCategory.salesIncome,
        statusLabel: 'Masuk Saldo',
        createdAt: now,
        scope: WalletScope.seller,
      ),
      WalletMutation(
        id: 'wd-1',
        title: 'Tarik Dompet Seller ke BCA',
        subtitle: 'Potongan bank Rp 2.500',
        referenceCode: 'WD-1',
        amount: 100000,
        type: WalletMutationType.debit,
        category: WalletMutationCategory.withdrawal,
        statusLabel: 'Diproses',
        createdAt: now,
        scope: WalletScope.seller,
      ),
    ]);

    expect(summary.userBalance, 125000);
    expect(summary.sellerBalance, 200000);
    expect(WalletRepository.bankWithdrawalFee, 2500);
  });

  testWidgets('WalletScreen memisahkan tab Dompet User dan Dompet Seller',
      (WidgetTester tester) async {
    final now = DateTime(2026, 12, 18, 3, 0);
    final walletProvider = WalletProvider(
      repository: _FakeWalletRepository(
        mutations: [
          WalletMutation(
            id: 'topup-1',
            title: 'Top-Up Saldo (Dompet User)',
            subtitle: 'Midtrans QRIS',
            referenceCode: 'TOPUP-1',
            amount: 150000,
            type: WalletMutationType.credit,
            category: WalletMutationCategory.topUp,
            statusLabel: 'Berhasil',
            createdAt: now,
            scope: WalletScope.user,
          ),
          WalletMutation(
            id: 'sell-1',
            title: 'Penjualan: Sepatu Sneakers',
            subtitle: 'Barang sampai',
            referenceCode: 'INV-99',
            amount: 450000,
            type: WalletMutationType.credit,
            category: WalletMutationCategory.salesIncome,
            statusLabel: 'Masuk Saldo',
            createdAt: now,
            scope: WalletScope.seller,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: WalletScreen(
          provider: walletProvider,
          isSeller: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dompet User (Rp 150.000)'), findsOneWidget);
    expect(find.text('Dompet Seller (Rp 450.000)'), findsOneWidget);
    expect(find.text('Top-Up'), findsOneWidget);
    expect(find.text('Penjualan: Sepatu Sneakers'), findsNothing);

    await tester.tap(find.text('Dompet Seller (Rp 450.000)'));
    await tester.pumpAndSettle();
    expect(find.text('Penjualan: Sepatu Sneakers'), findsOneWidget);
    expect(find.text('Top-Up'), findsNothing);
  });

  testWidgets('WalletScreen menyembunyikan Dompet Seller untuk user biasa',
      (WidgetTester tester) async {
    final now = DateTime(2026, 12, 18, 3, 0);
    final walletProvider = WalletProvider(
      repository: _FakeWalletRepository(
        mutations: [
          WalletMutation(
            id: 'topup-1',
            title: 'Top-Up Saldo (Dompet User)',
            subtitle: 'Midtrans QRIS',
            referenceCode: 'TOPUP-1',
            amount: 150000,
            type: WalletMutationType.credit,
            category: WalletMutationCategory.topUp,
            statusLabel: 'Berhasil',
            createdAt: now,
            scope: WalletScope.user,
          ),
          WalletMutation(
            id: 'sell-1',
            title: 'Penjualan: Sepatu Sneakers',
            subtitle: 'Barang sampai',
            referenceCode: 'INV-99',
            amount: 450000,
            type: WalletMutationType.credit,
            category: WalletMutationCategory.salesIncome,
            statusLabel: 'Masuk Saldo',
            createdAt: now,
            scope: WalletScope.seller,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: WalletScreen(
          provider: walletProvider,
          isSeller: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dompet User (PrelovePay)'), findsOneWidget);
    expect(find.textContaining('Dompet Seller'), findsNothing);
    expect(find.text('Top-Up'), findsOneWidget);
    expect(find.text('Penjualan: Sepatu Sneakers'), findsNothing);
  });

  testWidgets(
      'CatalogProductCard menampilkan harga nego hanya jika negotiatedPrice diisi',
      (WidgetTester tester) async {
    const product = ProductModel(
      id: 'prod-nego-card',
      sellerId: 'seller-1',
      title: 'Jaket Kulit Vintage',
      category: 'Outerwear',
      condition: 'Like New',
      price: 250000,
      isNegotiable: true,
      city: 'Denpasar',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              SizedBox(
                width: 180,
                height: 280,
                child: CatalogProductCard(
                  product: product,
                  negotiatedPrice: 190000,
                  onTap: () {},
                ),
              ),
              SizedBox(
                width: 180,
                height: 280,
                child: CatalogProductCard(
                  product: product,
                  onTap: () {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nego Deal'), findsOneWidget);
    expect(find.text('Rp 190.000'), findsOneWidget);
    expect(find.text('Bisa Nego'), findsOneWidget);
    expect(find.text('Rp 250.000'), findsNWidgets(2));
  });
}
