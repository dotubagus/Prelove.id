import 'package:flutter/material.dart';

import 'models/product.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const PreloveApp());
}

class PreloveApp extends StatelessWidget {
  const PreloveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'prelove.id',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: PreloveColors.primary,
          primary: PreloveColors.primary,
          surface: PreloveColors.background,
        ),
        scaffoldBackgroundColor: PreloveColors.background,
        fontFamily: 'Roboto',
      ),
      home: const HomeScreen(),
    );
  }
}
