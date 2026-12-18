import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env_config.dart';
import 'features/auth_profile/providers/auth_provider.dart';
import 'features/auth_profile/providers/profile_provider.dart';
import 'features/auth_profile/screens/login_screen.dart';
import 'features/catalog/providers/admin_catalog_provider.dart';
import 'features/catalog/providers/catalog_provider.dart';
import 'features/catalog/screens/admin_dashboard_screen.dart';
import 'features/seller/providers/seller_catalog_provider.dart';
import 'features/seller/providers/seller_orders_provider.dart';
import 'features/seller/providers/seller_product_form_provider.dart';
import 'features/seller/providers/seller_verification_provider.dart';
import 'features/seller/repositories/seller_order_repository.dart';
import 'features/seller/repositories/seller_product_form_repository.dart';
import 'features/seller/repositories/seller_product_repository.dart';
import 'features/seller/repositories/seller_verification_repository.dart';
import 'features/transaction/providers/cart_provider.dart';
import 'features/transaction/providers/chat_provider.dart';
import 'features/transaction/providers/checkout_order_provider.dart';
import 'features/transaction/providers/wallet_provider.dart';
import 'models/product.dart';
import 'screens/main_navigation_shell.dart';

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
    this.catalogProvider,
    this.adminCatalogProvider,
    this.chatProvider,
    this.cartProvider,
    this.checkoutOrderProvider,
    this.walletProvider,
    this.sellerCatalogProvider,
    this.sellerOrdersProvider,
    this.sellerProductFormProvider,
    this.sellerVerificationProvider,
    this.autoLoadCatalog = true,
  });

  final AuthProvider? authProvider;
  final ProfileProvider? profileProvider;
  final CatalogProvider? catalogProvider;
  final AdminCatalogProvider? adminCatalogProvider;
  final ChatProvider? chatProvider;
  final CartProvider? cartProvider;
  final CheckoutOrderProvider? checkoutOrderProvider;
  final WalletProvider? walletProvider;
  final SellerCatalogProvider? sellerCatalogProvider;
  final SellerOrdersProvider? sellerOrdersProvider;
  final SellerProductFormProvider? sellerProductFormProvider;
  final SellerVerificationProvider? sellerVerificationProvider;
  final bool autoLoadCatalog;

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
        ChangeNotifierProvider<CatalogProvider>(
          create: (_) => catalogProvider ?? CatalogProvider(),
        ),
        ChangeNotifierProvider<AdminCatalogProvider>(
          create: (_) => adminCatalogProvider ?? AdminCatalogProvider(),
        ),
        ChangeNotifierProvider<ChatProvider>(
          create: (_) => chatProvider ?? ChatProvider(),
        ),
        ChangeNotifierProvider<CartProvider>(
          create: (_) => cartProvider ?? CartProvider(),
        ),
        ChangeNotifierProvider<CheckoutOrderProvider>(
          create: (_) => checkoutOrderProvider ?? CheckoutOrderProvider(),
        ),
        ChangeNotifierProvider<WalletProvider>(
          create: (_) => walletProvider ?? WalletProvider(),
        ),
        ChangeNotifierProvider<SellerCatalogProvider>(
          create: (_) => sellerCatalogProvider ??
              SellerCatalogProvider(
                repository: SupabaseSellerProductRepository(),
              ),
        ),
        ChangeNotifierProvider<SellerOrdersProvider>(
          create: (_) => sellerOrdersProvider ??
              SellerOrdersProvider(
                repository: SupabaseSellerOrderRepository(),
              ),
        ),
        ChangeNotifierProvider<SellerProductFormProvider>(
          create: (_) => sellerProductFormProvider ??
              SellerProductFormProvider(
                repository: SupabaseSellerProductFormRepository(),
              ),
        ),
        ChangeNotifierProvider<SellerVerificationProvider>(
          create: (_) => sellerVerificationProvider ??
              SellerVerificationProvider(
                repository: SupabaseSellerVerificationRepository(),
              ),
        ),
      ],
      child: Consumer2<AuthProvider, ProfileProvider>(
        builder: (context, auth, profileProvider, _) {
          final isAdmin = profileProvider.profile?.isAdmin ?? false;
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
            home: !auth.isAuthenticated
                ? const LoginScreen()
                : (isAdmin
                    ? const AdminDashboardScreen()
                    : MainNavigationShell(autoLoadCatalog: autoLoadCatalog)),
          );
        },
      ),
    );
  }
}
