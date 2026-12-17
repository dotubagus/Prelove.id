import 'package:flutter/material.dart';

import '../models/product.dart';

/// Mobile top header adapted from the prelove.id web navbar:
/// brand wordmark + cart icon + auth buttons on row 1,
/// and rounded search bar on row 2.
class PreloveHeader extends StatelessWidget {
  const PreloveHeader({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onCartTap,
    required this.onLoginTap,
    required this.onRegisterTap,
    this.isAuthenticated = false,
    this.onProfileTap,
    this.onLogoutTap,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onCartTap;
  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;
  final bool isAuthenticated;
  final VoidCallback? onProfileTap;
  final VoidCallback? onLogoutTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: PreloveColors.background,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'prelove.id',
                    style: TextStyle(
                      color: PreloveColors.primary,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _CompactIconAction(
                icon: Icons.shopping_cart_outlined,
                tooltip: 'Keranjang',
                onTap: onCartTap,
              ),
              if (isAuthenticated) ...[
                const SizedBox(width: 6),
                _CompactIconAction(
                  icon: Icons.person_outline_rounded,
                  tooltip: 'Profil',
                  onTap: onProfileTap ?? () {},
                ),
                const SizedBox(width: 6),
                _CompactIconAction(
                  icon: Icons.logout_rounded,
                  tooltip: 'Keluar',
                  onTap: onLogoutTap ?? () {},
                ),
              ] else ...[
                const SizedBox(width: 6),
                TextButton(
                  onPressed: onLoginTap,
                  style: TextButton.styleFrom(
                    foregroundColor: PreloveColors.textPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Masuk',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                ElevatedButton(
                  onPressed: onRegisterTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PreloveColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Daftar',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: searchController,
            builder: (context, value, _) {
              return TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                textInputAction: TextInputAction.search,
                style: const TextStyle(
                  fontSize: 14,
                  color: PreloveColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Cari barang preloved impianmu...',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: PreloveColors.textMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: PreloveColors.textMuted,
                    size: 20,
                  ),
                  suffixIcon: value.text.isNotEmpty
                      ? IconButton(
                          onPressed: onClearSearch,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: PreloveColors.textSecondary,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: PreloveColors.surfaceSubtle,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: PreloveColors.primary,
                      width: 1.2,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CompactIconAction extends StatelessWidget {
  const _CompactIconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 20,
            color: PreloveColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
