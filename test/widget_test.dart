import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:preloveid/main.dart';
import 'package:preloveid/screens/home_screen.dart';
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
  });

  bool failInitialLoad;
  final bool locationSuccess;

  UserProfile _profile = const UserProfile(
    id: 'user-1',
    fullName: 'Dewa Putu Bagus',
    email: 'bagus@gmail.com',
    city: 'DENPASAR',
    address: 'Jl. Merdeka No. 1',
  );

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

  testWidgets('Berhasil login mengarahkan ke HomeScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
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

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Sesi aktif langsung ke HomeScreen dan filter berjalan',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(activeSession: true),
        ),
      ),
    );

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('prelove.id'), findsWidgets);
    expect(find.text('Masuk'), findsNothing);
    expect(find.text('Daftar'), findsNothing);
    expect(find.byTooltip('Profil'), findsOneWidget);
    expect(find.byTooltip('Keluar'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PreloveHeader),
        matching: find.byIcon(Icons.chat_bubble_outline_rounded),
      ),
      findsNothing,
    );
    expect(find.text('Jual-Beli\nbaju preloved'), findsOneWidget);
    expect(find.text('6 barang'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Chanel');
    await tester.pump();
    expect(find.text('1 barang'), findsOneWidget);
    expect(find.text('Authentic Chanel Dad Sandals'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(find.text('6 barang'), findsOneWidget);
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

  testWidgets('Berhasil registrasi mengarahkan ke HomeScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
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

    expect(find.byType(HomeScreen), findsOneWidget);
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

  testWidgets('Tombol Keluar di HomeScreen mengarahkan kembali ke LoginScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(activeSession: true),
        ),
      ),
    );

    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets(
      'Menu Akun dan ikon Profil membuka ProfileScreen dengan fallback GPS manual dan About Tim',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PreloveApp(
        authProvider: AuthProvider(
          repository: _FakeAuthRepository(activeSession: true),
        ),
        profileProvider: ProfileProvider(
          repository: _FakeProfileRepository(),
        ),
      ),
    );

    // Buka dari menu bawah "Akun"
    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('bagus@gmail.com'), findsOneWidget);
    expect(find.text('Tentang Tim Prelove.id'), findsOneWidget);
    expect(find.textContaining('2415051023'), findsOneWidget);
    expect(find.textContaining('2415051044'), findsOneWidget);
    expect(find.textContaining('2415051026'), findsOneWidget);
    expect(find.textContaining('2415051073'), findsOneWidget);

    // Ganti foto menampilkan pilihan Kamera & Galeri
    await tester.tap(find.text('Ganti Foto'));
    await tester.pumpAndSettle();
    expect(find.text('Ambil Foto dari Kamera'), findsOneWidget);
    expect(find.text('Pilih dari Galeri'), findsOneWidget);
    Navigator.of(tester.element(find.text('Pilih dari Galeri'))).pop();
    await tester.pumpAndSettle();

    // GPS ditolak tidak crash dan tampilkan fallback manual
    await tester.tap(find.text('Gunakan lokasi saya'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Izin lokasi ditolak. Silakan isi kota dan alamat pengiriman secara manual.',
      ),
      findsOneWidget,
    );

    // Simpan perubahan profil & alamat manual
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kota / Kabupaten'),
      'BULELENG',
    );
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Simpan Profil'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Profil'));
    await tester.pumpAndSettle();
    expect(
      find.text('Profil dan alamat pengiriman berhasil disimpan.'),
      findsOneWidget,
    );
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

    expect(find.text('Gunakan lokasi saya'), findsOneWidget);
    await tester.tap(find.text('Gunakan lokasi saya'));
    await tester.pumpAndSettle();

    expect(find.text('Singaraja'), findsOneWidget);
    expect(
      find.text('Jl. Udayana No. 11, Banyuasri, Buleleng'),
      findsOneWidget,
    );
  });
}
