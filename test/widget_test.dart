import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:preloveid/features/auth_profile/data/auth_repository.dart';
import 'package:preloveid/features/auth_profile/providers/auth_provider.dart';
import 'package:preloveid/features/auth_profile/screens/login_screen.dart';
import 'package:preloveid/main.dart';
import 'package:preloveid/screens/home_screen.dart';
import 'package:preloveid/widgets/prelove_header.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({
    this.activeSession = false,
    this.completer,
  });

  final bool activeSession;
  final Completer<User>? completer;

  @override
  bool get hasActiveSession => activeSession;

  @override
  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (completer != null) {
      return completer!.future;
    }
    return const User(
      id: 'user-1',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: '2026-01-01T00:00:00Z',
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
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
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
}
