import 'dart:collection';

/// Daftar resmi kurir toko selaras dengan checkout (T09).
const List<String> availableStoreCouriers = <String>[
  'JNE',
  'J&T',
  'SiCepat',
];

/// Model pengaturan kurir toko dan Mode Liburan seller.
class SellerStoreSettings {
  SellerStoreSettings({
    required Map<String, bool> activeCouriers,
    this.isVacationMode = false,
    this.vacationNote = '',
  }) : activeCouriers = UnmodifiableMapView<String, bool>(
          _normalizeCouriers(activeCouriers),
        );

  factory SellerStoreSettings.defaults() {
    return SellerStoreSettings(
      activeCouriers: <String, bool>{
        for (final courier in availableStoreCouriers) courier: true,
      },
      isVacationMode: false,
      vacationNote: '',
    );
  }

  final Map<String, bool> activeCouriers;
  final bool isVacationMode;
  final String vacationNote;

  List<String> get enabledCourierNames => availableStoreCouriers
      .where((courier) => activeCouriers[courier] == true)
      .toList();

  int get activeCourierCount => enabledCourierNames.length;

  bool isCourierEnabled(String courier) => activeCouriers[courier] == true;

  SellerStoreSettings copyWith({
    Map<String, bool>? activeCouriers,
    bool? isVacationMode,
    String? vacationNote,
  }) {
    return SellerStoreSettings(
      activeCouriers: activeCouriers ?? Map<String, bool>.from(this.activeCouriers),
      isVacationMode: isVacationMode ?? this.isVacationMode,
      vacationNote: vacationNote ?? this.vacationNote,
    );
  }

  static Map<String, bool> _normalizeCouriers(Map<String, bool> raw) {
    final normalized = <String, bool>{};
    for (final courier in availableStoreCouriers) {
      normalized[courier] = raw[courier] ?? false;
    }
    return normalized;
  }
}
