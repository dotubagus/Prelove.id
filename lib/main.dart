import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env_config.dart';
import 'models/product.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (EnvConfig.isConfigured) {
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      publishableKey: EnvConfig.supabaseAnonKey,
    );
  }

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
