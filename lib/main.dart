import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env_config.dart';
import 'features/auth_profile/providers/auth_provider.dart';
import 'features/auth_profile/providers/profile_provider.dart';
import 'features/auth_profile/screens/login_screen.dart';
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
  const PreloveApp({
    super.key,
    this.authProvider,
    this.profileProvider,
  });

  final AuthProvider? authProvider;
  final ProfileProvider? profileProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => authProvider ?? AuthProvider(),
        ),
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => profileProvider ?? ProfileProvider(),
        ),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, auth, _) {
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
            home: auth.isAuthenticated
                ? const HomeScreen()
                : const LoginScreen(),
          );
        },
      ),
    );
  }
}
