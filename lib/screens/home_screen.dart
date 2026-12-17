import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/auth_profile/providers/auth_provider.dart';
import '../features/auth_profile/screens/login_screen.dart';
import '../features/auth_profile/screens/profile_screen.dart';
import '../features/auth_profile/screens/register_screen.dart';
import '../models/product.dart';
import '../widgets/category_strip.dart';
import '../widgets/hero_banner.dart';
import '../widgets/mobile_footer.dart';
import '../widgets/prelove_header.dart';
import '../widgets/product_card.dart';

/// Initial mobile home screen adapted from the prelove.id web landing page.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _favoriteIds = <String>{};

  String _searchQuery = '';
  String? _selectedCategoryId;
  int _currentNavIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ProductItem> get _filteredProducts {
    final query = _searchQuery.trim().toLowerCase();
    return initialProducts.where((product) {
      final matchesCategory =
          _selectedCategoryId == null || product.categoryId == _selectedCategoryId;
      final matchesQuery = query.isEmpty ||
          product.title.toLowerCase().contains(query) ||
          product.location.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  void _showPreviewNotice(String label) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$label akan tersedia di tahap pengembangan berikutnya.'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _toggleFavorite(String productId) {
    setState(() {
      if (_favoriteIds.contains(productId)) {
        _favoriteIds.remove(productId);
      } else {
        _favoriteIds.add(productId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final products = _filteredProducts;
    final authProvider = context.watch<AuthProvider?>();
    final isAuthenticated = authProvider?.isAuthenticated ?? false;

    return Scaffold(
      backgroundColor: PreloveColors.background,
      body: SafeArea(
        child: Column(
          children: [
            PreloveHeader(
              searchController: _searchController,
              onSearchChanged: (value) => setState(() => _searchQuery = value),
              onClearSearch: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              isAuthenticated: isAuthenticated,
              onCartTap: () => _showPreviewNotice('Fitur Keranjang'),
              onProfileTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileScreen(),
                  ),
                );
              },
              onLogoutTap: () async {
                final provider = context.read<AuthProvider?>();
                await provider?.logout();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(
                    builder: (_) => const LoginScreen(),
                  ),
                  (_) => false,
                );
              },
              onLoginTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LoginScreen(),
                  ),
                );
              },
              onRegisterTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RegisterScreen(),
                  ),
                );
              },
            ),
            const Divider(color: PreloveColors.border, height: 1),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  SliverToBoxAdapter(
                    child: HeroBanner(
                      onStartSellingTap: () =>
                          _showPreviewNotice('Mulai Berjualan'),
                      onHowItWorksTap: () =>
                          _showPreviewNotice('Panduan Cara Kerja'),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  SliverToBoxAdapter(
                    child: CategoryStrip(
                      categories: initialCategories,
                      selectedCategoryId: _selectedCategoryId,
                      onCategorySelected: (categoryId) =>
                          setState(() => _selectedCategoryId = categoryId),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 20)),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Katalog Terbaru',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: PreloveColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${products.length} barang',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: PreloveColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  if (products.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 40,
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 44,
                              color: PreloveColors.textMuted,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Barang belum ditemukan',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: PreloveColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Coba kata kunci lain atau pilih kategori berbeda.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: PreloveColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _selectedCategoryId = null;
                                });
                              },
                              child: const Text('Reset Filter'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.64,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final product = products[index];
                            return ProductCard(
                              product: product,
                              isFavorite: _favoriteIds.contains(product.id),
                              onToggleFavorite: () =>
                                  _toggleFavorite(product.id),
                              onTap: () =>
                                  _showPreviewNotice('Detail ${product.title}'),
                            );
                          },
                          childCount: products.length,
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: MobileFooter(
                      onLinkTap: (link) => _showPreviewNotice(link),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentNavIndex,
        backgroundColor: PreloveColors.background,
        indicatorColor: PreloveColors.primaryLight,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        height: 64,
        onDestinationSelected: (index) async {
          if (index == 4) {
            final loggedIn =
                context.read<AuthProvider?>()?.isAuthenticated ?? false;
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    loggedIn ? const ProfileScreen() : const LoginScreen(),
              ),
            );
            if (!mounted) return;
            setState(() => _currentNavIndex = 0);
            return;
          }
          setState(() => _currentNavIndex = index);
          if (index != 0) {
            const labels = [
              'Beranda',
              'Kategori',
              'Jual Barang',
              'Chat',
              'Akun',
            ];
            _showPreviewNotice('Menu ${labels[index]}');
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: PreloveColors.primary),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon:
                Icon(Icons.grid_view_rounded, color: PreloveColors.primary),
            label: 'Kategori',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline_rounded),
            selectedIcon:
                Icon(Icons.add_circle_rounded, color: PreloveColors.primary),
            label: 'Jual',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon:
                Icon(Icons.chat_bubble_rounded, color: PreloveColors.primary),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon:
                Icon(Icons.person_rounded, color: PreloveColors.primary),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}
