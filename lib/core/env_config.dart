class EnvConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const midtransClientKey =
      String.fromEnvironment('MIDTRANS_CLIENT_KEY');
  static const midtransServerKey =
      String.fromEnvironment('MIDTRANS_SERVER_KEY');
  static const midtransKeyName = String.fromEnvironment('MIDTRANS_KEY_NAME');
  static const midtransSnapEndpoint =
      String.fromEnvironment('MIDTRANS_SNAP_ENDPOINT');

  static const rajaOngkirApiKey = String.fromEnvironment('RAJAONGKIR_API_KEY');

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get isMidtransConfigured => midtransClientKey.isNotEmpty;

  static bool get isMidtransServerConfigured => midtransServerKey.isNotEmpty;

  static bool get isRajaOngkirConfigured => rajaOngkirApiKey.isNotEmpty;
}
