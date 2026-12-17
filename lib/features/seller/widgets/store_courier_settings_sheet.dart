import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/product.dart';
import '../models/store_settings.dart';
import '../providers/seller_orders_provider.dart';

/// Panel pengaturan Kurir Toko & Mode Liburan untuk tab maupun modal sheet.
class StoreCourierSettingsPanel extends StatefulWidget {
  const StoreCourierSettingsPanel({super.key});

  @override
  State<StoreCourierSettingsPanel> createState() =>
      _StoreCourierSettingsPanelState();
}

class _StoreCourierSettingsPanelState extends State<StoreCourierSettingsPanel> {
  final TextEditingController _vacationNoteController = TextEditingController();
  late Map<String, bool> _couriers;
  bool _isVacationMode = false;
  String? _validationError;
  SellerStoreSettings? _lastSyncedSettings;

  @override
  void initState() {
    super.initState();
    _couriers = Map<String, bool>.from(
      SellerStoreSettings.defaults().activeCouriers,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final providerSettings = context.watch<SellerOrdersProvider>().storeSettings;
    if (_lastSyncedSettings != providerSettings) {
      _syncFrom(providerSettings);
    }
  }

  void _syncFrom(SellerStoreSettings settings) {
    _lastSyncedSettings = settings;
    _couriers = Map<String, bool>.from(settings.activeCouriers);
    _isVacationMode = settings.isVacationMode;
    if (_vacationNoteController.text != settings.vacationNote) {
      _vacationNoteController.text = settings.vacationNote;
    }
    _validationError = null;
  }

  @override
  void dispose() {
    _vacationNoteController.dispose();
    super.dispose();
  }

  void _toggleCourier(
    SellerOrdersProvider provider,
    String courier,
    bool nextValue,
  ) {
    final draft = SellerStoreSettings(
      activeCouriers: _couriers,
      isVacationMode: _isVacationMode,
      vacationNote: _vacationNoteController.text,
    );

    if (!provider.canToggleCourier(draft, courier, nextValue)) {
      const msg = 'Minimal 1 kurir toko harus aktif.';
      setState(() => _validationError = msg);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(msg),
            backgroundColor: Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    setState(() {
      _couriers[courier] = nextValue;
      _validationError = null;
    });
  }

  Future<void> _saveSettings(SellerOrdersProvider provider) async {
    FocusScope.of(context).unfocus();

    final settings = SellerStoreSettings(
      activeCouriers: _couriers,
      isVacationMode: _isVacationMode,
      vacationNote: _vacationNoteController.text,
    );

    if (settings.activeCourierCount == 0) {
      setState(() {
        _validationError = 'Minimal 1 kurir toko harus tetap aktif.';
      });
      return;
    }

    final success = await provider.saveStoreSettings(settings);
    if (!mounted) return;

    if (success) {
      _lastSyncedSettings = provider.storeSettings;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              provider.actionSuccessMessage ??
                  'Pengaturan kurir & toko berhasil disimpan.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              provider.actionErrorMessage ??
                  'Gagal menyimpan pengaturan toko.',
            ),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SellerOrdersProvider>();
    final isLoading = provider.isLoadingSettings;
    final isSaving = provider.isSavingSettings;

    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(color: PreloveColors.primary),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _StoreStatusBanner(
          isVacationMode: _isVacationMode,
          vacationNote: _vacationNoteController.text.trim(),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: PreloveColors.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: PreloveColors.border),
          ),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile.adaptive(
                value: _isVacationMode,
                activeTrackColor: PreloveColors.primary,
                title: const Text(
                  'Mode Liburan Toko',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: PreloveColors.textPrimary,
                  ),
                ),
                subtitle: const Text(
                  'Tandai toko sedang libur sementara untuk menginformasikan calon pembeli.',
                  style: TextStyle(
                    fontSize: 12,
                    color: PreloveColors.textSecondary,
                  ),
                ),
                onChanged: isSaving
                    ? null
                    : (value) => setState(() => _isVacationMode = value),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: TextFormField(
                  controller: _vacationNoteController,
                  enabled: !isSaving,
                  maxLines: 2,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Catatan Liburan (Opsional)',
                    hintText: 'Contoh: Libur akhir pekan, pengiriman mulai Senin.',
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      color: PreloveColors.textSecondary,
                    ),
                    hintStyle: const TextStyle(
                      fontSize: 12.5,
                      color: PreloveColors.textMuted,
                    ),
                    filled: true,
                    fillColor: PreloveColors.surfaceSubtle,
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
                      borderSide: const BorderSide(
                        color: PreloveColors.primary,
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: PreloveColors.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: PreloveColors.border),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Text(
                  'Kurir Pengiriman Toko',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: PreloveColors.textPrimary,
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Text(
                  'Pilih kurir yang tersedia untuk toko Anda (minimal 1 kurir harus aktif).',
                  style: TextStyle(
                    fontSize: 12,
                    color: PreloveColors.textSecondary,
                  ),
                ),
              ),
              for (final courier in availableStoreCouriers)
                SwitchListTile.adaptive(
                  value: _couriers[courier] == true,
                  activeTrackColor: PreloveColors.primary,
                  title: Text(
                    courier,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: PreloveColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    _courierDescription(courier),
                    style: const TextStyle(
                      fontSize: 12,
                      color: PreloveColors.textSecondary,
                    ),
                  ),
                  onChanged: isSaving
                      ? null
                      : (value) => _toggleCourier(provider, courier, value),
                ),
              if (_validationError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    _validationError!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (kIsWeb) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Text(
              'Catatan Web: Pengaturan kurir dan Mode Liburan disimpan sementara selama sesi browser aktif. '
              'Penyimpanan lokal SQLite permanen aktif di Android/mobile.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.35,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        SizedBox(
          height: 46,
          child: ElevatedButton.icon(
            onPressed: isSaving ? null : () => _saveSettings(provider),
            style: ElevatedButton.styleFrom(
              backgroundColor: PreloveColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_outlined, size: 19),
            label: Text(
              isSaving ? 'Menyimpan...' : 'Simpan Pengaturan',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _courierDescription(String courier) {
    switch (courier) {
      case 'JNE':
        return 'JNE Reguler / YES';
      case 'J&T':
        return 'J&T Express';
      case 'SiCepat':
        return 'SiCepat REG / BEST';
      default:
        return 'Layanan pengiriman reguler';
    }
  }
}

/// Modal bottom sheet wrapper bila pengaturan dibuka sebagai sheet terpisah.
class StoreCourierSettingsSheet extends StatelessWidget {
  const StoreCourierSettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 560,
      child: StoreCourierSettingsPanel(),
    );
  }
}

class _StoreStatusBanner extends StatelessWidget {
  const _StoreStatusBanner({
    required this.isVacationMode,
    required this.vacationNote,
  });

  final bool isVacationMode;
  final String vacationNote;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isVacationMode
            ? const Color(0xFFFEF3C7)
            : PreloveColors.negoBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isVacationMode
              ? const Color(0xFFFCD34D)
              : const Color(0xFFA7F3D0),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isVacationMode
                ? Icons.beach_access_outlined
                : Icons.storefront_outlined,
            size: 20,
            color: isVacationMode
                ? const Color(0xFFB45309)
                : PreloveColors.negoText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isVacationMode ? 'Toko Sedang Libur' : 'Toko Aktif',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: isVacationMode
                        ? const Color(0xFF92400E)
                        : PreloveColors.negoText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isVacationMode
                      ? (vacationNote.isNotEmpty
                          ? vacationNote
                          : 'Pengiriman ditunda sementara selama Mode Liburan aktif.')
                      : 'Toko siap menerima dan memproses pesanan masuk.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: isVacationMode
                        ? const Color(0xFF92400E)
                        : PreloveColors.negoText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
