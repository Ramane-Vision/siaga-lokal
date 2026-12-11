/// Alamat backend Siaga Lokal. Kosong = mode data tiruan (tanpa jaringan).
/// Contoh: flutter run -d chrome --dart-define=API_BASE=http://localhost:8080
const String kApiBase = String.fromEnvironment('API_BASE');

bool get useMockData => kApiBase.isEmpty;
