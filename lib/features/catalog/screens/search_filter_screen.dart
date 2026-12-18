import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../models/product_model.dart';
import '../providers/catalog_provider.dart';
import '../widgets/catalog_product_card.dart';
import 'product_detail_screen.dart';

/// Screen 5 (T05): Pencarian & Filter Katalog.
///
/// Membutuhkan [CatalogProvider] yang sudah disediakan pada widget tree.
class SearchFilterScreen extends StatefulWidget {
  const SearchFilterScreen({
    super.key,
    this.initialQuery,
    this.initialCategoryId,
    this.onProductTap,
    this.autoFocusSearch = false,
  });

  /// Kata kunci awal jika dibuka dari layar sebelumnya.
  final String? initialQuery;

  /// ID kategori awal jika dibuka dari strip kategori di beranda.
  final String? initialCategoryId;

  /// Callback saat kartu produk diketuk (diarahkan ke T06 Detail Produk).
  final ValueChanged<ProductModel>? onProductTap;

  /// Jika `true`, kolom pencarian langsung fokus saat halaman dibuka.
  final bool autoFocusSearch;

  @override
  State<SearchFilterScreen> createState() => _SearchFilterScreenState();
}

class _SearchFilterScreenState extends State<SearchFilterScreen> {
  final GlobalKey<FormState> _priceFormKey = GlobalKey<FormState>();
  late final TextEditingController _searchController;
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();

  String? _draftCategoryId;
  String? _draftCondition;
  CatalogSortOption _draftSortBy = CatalogSortOption.newest;
  String? _priceRangeError;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery ?? '');
    _draftCategoryId = findCatalogCategoryById(widget.initialCategoryId)?.id;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<CatalogProvider>();
      provider.prepareSearch(
        initialQuery: widget.initialQuery,
        initialCategoryId: _draftCategoryId,
      );
      provider.executeSearch();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  int? _parsePrice(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return int.tryParse(trimmed);
  }

  bool _validatePriceInputs() {
    final formValid = _priceFormKey.currentState?.validate() ?? true;
    final minText = _minPriceController.text.trim();
    final maxText = _maxPriceController.text.trim();
    final minVal = _parsePrice(minText);
    final maxVal = _parsePrice(maxText);

    String? rangeError;
    if (minVal != null && maxVal != null && minVal > maxVal) {
      rangeError = 'Harga minimum tidak boleh lebih besar dari harga maksimum.';
    }

    setState(() {
      _priceRangeError = rangeError;
    });

    return formValid && rangeError == null;
  }

  Future<void> _applyFilters() async {
    if (!_validatePriceInputs()) return;
    FocusScope.of(context).unfocus();

    final minPrice = _parsePrice(_minPriceController.text);
    final maxPrice = _parsePrice(_maxPriceController.text);

    await context.read<CatalogProvider>().applySearchFilters(
          query: _searchController.text,
          categoryId: _draftCategoryId,
          updateCategory: true,
          condition: _draftCondition,
          updateCondition: true,
          minPrice: minPrice,
          updateMinPrice: true,
          maxPrice: maxPrice,
          updateMaxPrice: true,
          sortBy: _draftSortBy,
        );
  }

  Future<void> _resetAllFilters() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _searchController.clear();
      _minPriceController.clear();
      _maxPriceController.clear();
      _draftCategoryId = null;
      _draftCondition = null;
      _draftSortBy = CatalogSortOption.newest;
      _priceRangeError = null;
    });
    _priceFormKey.currentState?.reset();
    await context.read<CatalogProvider>().resetAllFilters();
  }

  void _openProductDetail(ProductModel product) {
    final provider = context.read<CatalogProvider>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<CatalogProvider>.value(
          value: provider,
          child: ProductDetailScreen(product: product),
        ),
      ),
    );
  }

  String? _validateSinglePriceField(String? value, String fieldLabel) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return '$fieldLabel harus berupa angka.';
    }
    if (parsed < 0) {
      return '$fieldLabel tidak boleh negatif.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PreloveColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchHeader(),
            const Divider(color: PreloveColors.border, height: 1),
            Expanded(
              child: Consumer<CatalogProvider>(
                builder: (context, provider, _) {
                  final results = provider.searchResults;
                  return RefreshIndicator(
                    color: PreloveColors.primary,
                    onRefresh: provider.executeSearch,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: _buildFilterToolbar(provider),
                        ),
                        const SliverToBoxAdapter(
                          child: Divider(color: PreloveColors.border, height: 1),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 12)),
                        _buildResultContent(provider, results),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchHeader() {
    return Container(
      color: PreloveColors.background,
      padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: 'Kembali',
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: PreloveColors.textPrimary,
            ),
          ),
          Expanded(
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchController,
              builder: (context, value, _) {
                return TextField(
                  controller: _searchController,
                  autofocus: widget.autoFocusSearch,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _applyFilters(),
                  style: const TextStyle(
                    fontSize: 14,
                    color: PreloveColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Cari nama barang, deskripsi, atau kota...',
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
                            tooltip: 'Hapus kata kunci',
                            onPressed: () {
                              _searchController.clear();
                              _applyFilters();
                            },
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
          ),
        ],
      ),
    );
  }

  Widget _buildFilterToolbar(CatalogProvider provider) {
    final activeCount = provider.activeFilterCount;
    final countText = provider.isSearching
        ? 'Mencari produk...'
        : provider.hasSearchError
            ? 'Hasil pencarian'
            : '${provider.searchResults.length} barang ditemukan';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              countText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: PreloveColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () => _openFilterPopup(provider),
            style: TextButton.styleFrom(
              foregroundColor: PreloveColors.primary,
              backgroundColor: PreloveColors.primaryLight,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: Text(
              activeCount > 0 ? 'Filter ($activeCount)' : 'Filter',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilterPopup(CatalogProvider provider) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PreloveColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: DraggableScrollableSheet(
                initialChildSize: 0.78,
                minChildSize: 0.5,
                maxChildSize: 0.92,
                expand: false,
                builder: (_, scrollController) {
                  return Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: PreloveColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Filter Pencarian',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: PreloveColors.textPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  Navigator.of(sheetContext).pop(),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: PreloveColors.border),
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          child: _buildFilterPanel(
                            provider.isSearching,
                            onDraftChanged: () => setModalState(() {}),
                            onApplyPressed: () {
                              Navigator.of(sheetContext).pop();
                              _applyFilters();
                            },
                            onResetPressed: () {
                              Navigator.of(sheetContext).pop();
                              _resetAllFilters();
                            },
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFilterPanel(
    bool isBusy, {
    VoidCallback? onDraftChanged,
    VoidCallback? onApplyPressed,
    VoidCallback? onResetPressed,
  }) {
    return Container(
      color: PreloveColors.background,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FilterSectionLabel('Kategori'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip(
                label: 'Semua Kategori',
                selected: _draftCategoryId == null,
                onSelected: () {
                  setState(() => _draftCategoryId = null);
                  onDraftChanged?.call();
                },
              ),
              ...catalogCategories.map(
                (category) => _buildFilterChip(
                  label: category.label,
                  selected: _draftCategoryId == category.id,
                  onSelected: () {
                    setState(() => _draftCategoryId = category.id);
                    onDraftChanged?.call();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _FilterSectionLabel('Kondisi'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip(
                label: 'Semua Kondisi',
                selected: _draftCondition == null,
                onSelected: () {
                  setState(() => _draftCondition = null);
                  onDraftChanged?.call();
                },
              ),
              ...catalogConditions.map(
                (condition) => _buildFilterChip(
                  label: condition,
                  selected: _draftCondition == condition,
                  onSelected: () {
                    setState(() => _draftCondition = condition);
                    onDraftChanged?.call();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _FilterSectionLabel('Urutkan'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: CatalogSortOption.values
                .map(
                  (option) => _buildFilterChip(
                    label: option.label,
                    selected: _draftSortBy == option,
                    onSelected: () {
                      setState(() => _draftSortBy = option);
                      onDraftChanged?.call();
                    },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          const _FilterSectionLabel('Rentang Harga (Rupiah)'),
          const SizedBox(height: 8),
          Form(
            key: _priceFormKey,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _minPriceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    validator: (value) =>
                        _validateSinglePriceField(value, 'Harga min'),
                    onChanged: (_) {
                      if (_priceRangeError != null) {
                        setState(() => _priceRangeError = null);
                      }
                    },
                    decoration: _priceInputDecoration('Min'),
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                  child: Text(
                    '–',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: PreloveColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: TextFormField(
                    controller: _maxPriceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    validator: (value) =>
                        _validateSinglePriceField(value, 'Harga max'),
                    onChanged: (_) {
                      if (_priceRangeError != null) {
                        setState(() => _priceRangeError = null);
                      }
                    },
                    decoration: _priceInputDecoration('Max'),
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
              ],
            ),
          ),
          if (_priceRangeError != null) ...[
            const SizedBox(height: 6),
            Text(
              _priceRangeError!,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.redAccent,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      isBusy ? null : (onResetPressed ?? _resetAllFilters),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PreloveColors.textPrimary,
                    side: const BorderSide(color: PreloveColors.border),
                    backgroundColor: PreloveColors.background,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Reset Semua Filter',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: isBusy ? null : (onApplyPressed ?? _applyFilters),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PreloveColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Terapkan Filter',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _priceInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      prefixText: 'Rp ',
      prefixStyle: const TextStyle(
        fontSize: 13,
        color: PreloveColors.textSecondary,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(
        fontSize: 13,
        color: PreloveColors.textMuted,
      ),
      filled: true,
      fillColor: PreloveColors.background,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: PreloveColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: PreloveColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: PreloveColors.primary, width: 1.2),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: PreloveColors.primaryLight,
      backgroundColor: PreloveColors.background,
      side: BorderSide(
        color: selected ? PreloveColors.primary : PreloveColors.border,
        width: selected ? 1.2 : 1,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? PreloveColors.primary : PreloveColors.textSecondary,
      ),
    );
  }

  Widget _buildResultContent(
    CatalogProvider provider,
    List<ProductModel> results,
  ) {
    if (provider.isSearching || provider.searchStatus == CatalogStatus.initial) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 56, horizontal: 24),
          child: Column(
            children: [
              CircularProgressIndicator(color: PreloveColors.primary),
              SizedBox(height: 14),
              Text(
                'Mencari produk yang sesuai...',
                style: TextStyle(
                  fontSize: 13.5,
                  color: PreloveColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.hasSearchError) {
      return SliverToBoxAdapter(
        child: _SearchStateMessage(
          icon: Icons.cloud_off_rounded,
          title: 'Gagal memuat hasil pencarian',
          description: provider.searchErrorMessage ??
              'Terjadi kendala saat mencari produk. Silakan coba lagi.',
          actionLabel: 'Coba Lagi',
          onAction: provider.executeSearch,
        ),
      );
    }

    if (results.isEmpty) {
      return SliverToBoxAdapter(
        child: _SearchStateMessage(
          icon: Icons.search_off_rounded,
          title: 'Produk tidak ditemukan',
          description:
              'Tidak ada barang yang cocok dengan kata kunci atau filter saat ini. '
              'Coba ubah filter atau atur ulang pencarian.',
          actionLabel: 'Reset Semua Filter',
          onAction: _resetAllFilters,
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.64,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = results[index];
            return CatalogProductCard(
              product: product,
              negotiatedPrice: provider.acceptedOfferPriceFor(product.id),
              onTap: () {
                if (widget.onProductTap != null) {
                  widget.onProductTap!(product);
                } else {
                  _openProductDetail(product);
                }
              },
            );
          },
          childCount: results.length,
        ),
      ),
    );
  }
}

class _FilterSectionLabel extends StatelessWidget {
  const _FilterSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: PreloveColors.textPrimary,
      ),
    );
  }
}

class _SearchStateMessage extends StatelessWidget {
  const _SearchStateMessage({
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      child: Column(
        children: [
          Icon(
            icon,
            size: 46,
            color: PreloveColors.textMuted,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: PreloveColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: PreloveColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onAction,
            style: OutlinedButton.styleFrom(
              foregroundColor: PreloveColors.primary,
              side: const BorderSide(color: PreloveColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
