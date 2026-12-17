import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/product_draft.dart';
import '../models/seller_product.dart';
import '../repositories/seller_product_form_repository.dart';
import '../repositories/seller_product_repository.dart';

/// Hasil pengiriman form tambah/edit produk.
class SellerProductSubmitResult {
  const SellerProductSubmitResult({
    this.product,
    this.savedAsOfflineDraft = false,
  });

  final SellerProduct? product;
  final bool savedAsOfflineDraft;

  bool get isSuccess => product != null || savedAsOfflineDraft;
}

/// State management (`ChangeNotifier`) untuk Screen 11: Form Tambah/Edit Produk & Draft SQLite.
class SellerProductFormProvider extends ChangeNotifier {
  SellerProductFormProvider({
    required this._repository,
  });

  final SellerProductFormRepository _repository;

  List<ProductDraft> _drafts = const <ProductDraft>[];
  bool _isSubmitting = false;
  bool _isLoadingDrafts = false;
  bool _isProductOfflineSaved = false;
  String? _errorMessage;
  String? _successMessage;
  final Set<int> _processingDraftIds = <int>{};
  bool _isDisposed = false;

  List<ProductDraft> get drafts => UnmodifiableListView(_drafts);
  bool get isSubmitting => _isSubmitting;
  bool get isLoadingDrafts => _isLoadingDrafts;
  bool get isProductOfflineSaved => _isProductOfflineSaved;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  bool isDraftProcessing(int? draftId) =>
      draftId != null && _processingDraftIds.contains(draftId);

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    _isProductOfflineSaved = false;
    _safeNotify();
  }

  Future<void> loadDrafts() async {
    _isLoadingDrafts = true;
    _safeNotify();

    try {
      _drafts = await _repository.getDrafts();
    } on SellerRepositoryException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar draft produk lokal.';
    } finally {
      _isLoadingDrafts = false;
      _safeNotify();
    }
  }

  Future<SellerProductSubmitResult> submitProduct({
    SellerProduct? existingProduct,
    int? sourceDraftId,
    required String title,
    String? description,
    required String category,
    required String condition,
    required int price,
    required bool isNegotiable,
    required String city,
    required int stock,
    Uint8List? imageBytes,
    String? imageFileName,
    String? imageContentType,
    String? localImagePath,
  }) async {
    if (_isSubmitting) {
      return const SellerProductSubmitResult();
    }

    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    _isProductOfflineSaved = false;
    _safeNotify();

    final isEditMode = existingProduct != null;
    final resolvedContentType = imageContentType ??
        SupabaseSellerProductFormRepository.inferImageContentType(
          imageFileName ?? 'product.jpg',
        );

    try {
      String? uploadedImageUrl = existingProduct?.imageUrl;

      if (imageBytes != null && imageBytes.isNotEmpty) {
        uploadedImageUrl = await _repository.uploadProductImage(
          bytes: imageBytes,
          fileName: imageFileName ?? 'product.jpg',
          contentType: resolvedContentType,
        );
      }

      final SellerProduct savedProduct;
      if (isEditMode) {
        savedProduct = await _repository.updateProduct(
          productId: existingProduct.id,
          title: title,
          description: description,
          category: category,
          condition: condition,
          price: price,
          isNegotiable: isNegotiable,
          city: city,
          imageUrl: uploadedImageUrl,
          stock: stock,
        );
        _successMessage = 'Produk "${savedProduct.title}" berhasil diperbarui.';
      } else {
        savedProduct = await _repository.createProduct(
          title: title,
          description: description,
          category: category,
          condition: condition,
          price: price,
          isNegotiable: isNegotiable,
          city: city,
          imageUrl: uploadedImageUrl,
          stock: stock,
        );
        if (sourceDraftId != null) {
          await _repository.deleteDraft(sourceDraftId);
          _drafts = _drafts.where((d) => d.id != sourceDraftId).toList();
        }
        _successMessage =
            'Produk "${savedProduct.title}" berhasil ditambahkan ke katalog.';
      }

      return SellerProductSubmitResult(product: savedProduct);
    } on SellerRepositoryException catch (e) {
      if (!isEditMode && e.isNetworkError && !e.isAuthError) {
        return _saveOfflineDraftFallback(
          draftId: sourceDraftId,
          title: title,
          description: description,
          category: category,
          condition: condition,
          price: price,
          isNegotiable: isNegotiable,
          city: city,
          localImagePath: localImagePath,
          webImagePayload: (imageBytes != null && imageBytes.isNotEmpty)
              ? DraftImagePayload(
                  bytes: imageBytes,
                  fileName: imageFileName ?? 'product.jpg',
                  contentType: resolvedContentType,
                )
              : null,
        );
      }
      _errorMessage = e.message;
      return const SellerProductSubmitResult();
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan tidak terduga saat menyimpan produk.';
      return const SellerProductSubmitResult();
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  Future<SellerProductSubmitResult> _saveOfflineDraftFallback({
    int? draftId,
    required String title,
    String? description,
    required String category,
    required String condition,
    required int price,
    required bool isNegotiable,
    required String city,
    String? localImagePath,
    DraftImagePayload? webImagePayload,
  }) async {
    try {
      final draft = ProductDraft(
        id: draftId,
        title: title.trim(),
        description: (description != null && description.trim().isNotEmpty)
            ? description.trim()
            : null,
        category: category.trim(),
        condition: condition.trim(),
        price: price,
        isNegotiable: isNegotiable,
        city: city.trim(),
        localImagePath: localImagePath,
        createdAt: DateTime.now(),
      );

      await _repository.saveDraft(
        draft,
        webImagePayload: webImagePayload,
      );
      _drafts = await _repository.getDrafts();
      _isProductOfflineSaved = true;
      _errorMessage = null;
      _successMessage =
          'Koneksi bermasalah. Produk disimpan sebagai draft lokal dan dapat dikirim ulang saat online.';
      return const SellerProductSubmitResult(savedAsOfflineDraft: true);
    } on SellerRepositoryException catch (e) {
      _errorMessage =
          'Gagal mengunggah produk dan gagal menyimpan draft: ${e.message}';
      return const SellerProductSubmitResult();
    }
  }

  Future<bool> saveAsDraft({
    int? draftId,
    required String title,
    String? description,
    required String category,
    required String condition,
    required int price,
    required bool isNegotiable,
    required String city,
    String? localImagePath,
    Uint8List? imageBytes,
    String? imageFileName,
    String? imageContentType,
  }) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    _isProductOfflineSaved = false;
    _safeNotify();

    try {
      final resolvedContentType = imageContentType ??
          SupabaseSellerProductFormRepository.inferImageContentType(
            imageFileName ?? 'product.jpg',
          );

      final draft = ProductDraft(
        id: draftId,
        title: title.trim(),
        description: (description != null && description.trim().isNotEmpty)
            ? description.trim()
            : null,
        category: category.trim(),
        condition: condition.trim(),
        price: price,
        isNegotiable: isNegotiable,
        city: city.trim(),
        localImagePath: localImagePath,
        createdAt: DateTime.now(),
      );

      await _repository.saveDraft(
        draft,
        webImagePayload: (imageBytes != null && imageBytes.isNotEmpty)
            ? DraftImagePayload(
                bytes: imageBytes,
                fileName: imageFileName ?? 'product.jpg',
                contentType: resolvedContentType,
              )
            : null,
      );

      _drafts = await _repository.getDrafts();
      _isProductOfflineSaved = true;
      _successMessage =
          'Produk "${draft.title}" disimpan ke draft lokal.';
      return true;
    } on SellerRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menyimpan produk sebagai draft lokal.';
      return false;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  Future<SellerProduct?> retryDraft(ProductDraft draft) async {
    final draftId = draft.id;
    if (draftId == null || _processingDraftIds.contains(draftId)) {
      return null;
    }

    _processingDraftIds.add(draftId);
    _errorMessage = null;
    _successMessage = null;
    _isProductOfflineSaved = false;
    _safeNotify();

    try {
      String? imageUrl;
      if (draft.hasLocalImage) {
        final imagePayload = await _repository.readDraftImage(draft);
        if (imagePayload != null) {
          imageUrl = await _repository.uploadProductImage(
            bytes: imagePayload.bytes,
            fileName: imagePayload.fileName,
            contentType: imagePayload.contentType,
          );
        }
      }

      final created = await _repository.createProduct(
        title: draft.title,
        description: draft.description,
        category: draft.category,
        condition: draft.condition,
        price: draft.price,
        isNegotiable: draft.isNegotiable,
        city: draft.city,
        imageUrl: imageUrl,
        stock: 1,
      );

      await _repository.deleteDraft(draftId);
      _drafts = _drafts.where((item) => item.id != draftId).toList();
      _successMessage =
          'Draft "${created.title}" berhasil dikirim ulang ke katalog.';
      return created;
    } on SellerRepositoryException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Gagal mengirim ulang draft produk.';
      return null;
    } finally {
      _processingDraftIds.remove(draftId);
      _safeNotify();
    }
  }

  Future<bool> deleteDraft(int draftId) async {
    if (_processingDraftIds.contains(draftId)) return false;

    _processingDraftIds.add(draftId);
    _errorMessage = null;
    _successMessage = null;
    _safeNotify();

    try {
      await _repository.deleteDraft(draftId);
      _drafts = _drafts.where((item) => item.id != draftId).toList();
      _successMessage = 'Draft produk berhasil dihapus.';
      return true;
    } on SellerRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menghapus draft produk.';
      return false;
    } finally {
      _processingDraftIds.remove(draftId);
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
