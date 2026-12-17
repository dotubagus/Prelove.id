import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:preloveid/main.dart';
import 'package:preloveid/widgets/prelove_header.dart';

void main() {
  testWidgets('Menampilkan tampilan awal prelove.id dan filter berjalan',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PreloveApp());

    // Header & Hero Banner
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
    expect(find.text('Mulai berjualan'), findsOneWidget);
    expect(find.text('Cara kerjanya'), findsOneWidget);

    // Kategori & Katalog Terbaru
    expect(find.text('Telusuri Kategori'), findsOneWidget);
    expect(find.text('Katalog Terbaru'), findsOneWidget);
    expect(find.text('6 barang'), findsOneWidget);

    // Filter menggunakan kolom pencarian
    await tester.enterText(find.byType(TextField), 'Chanel');
    await tester.pump();
    expect(find.text('1 barang'), findsOneWidget);
    expect(find.text('Authentic Chanel Dad Sandals'), findsOneWidget);

    // Reset pencarian
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(find.text('6 barang'), findsOneWidget);

    // Scroll kategori horizontal ke Aksesoris lalu tap
    await tester.drag(find.byType(ListView), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aksesoris'));
    await tester.pump();
    expect(find.text('1 barang'), findsOneWidget);
    expect(find.text('Anting Channel'), findsOneWidget);
  });
}
