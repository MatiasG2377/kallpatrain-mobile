/// Configuración de conexión hacia la API de kallpaTrain.
///
/// Se configura en tiempo de compilación con:
/// `--dart-define=API_BASE_URL=https://tu-api.com`
class ApiConfig {
  const ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
}
