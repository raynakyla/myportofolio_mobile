/// Backend origin configured at compile time with --dart-define=API_BASE_URL=...
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static Uri get experiencesUri =>
      Uri.parse(baseUrl).resolve('/api/v1/experiences/');

  static Uri experienceUri(String id) =>
      experiencesUri.resolveUri(Uri(pathSegments: [id, '']));

  static Uri get projectsUri => Uri.parse(baseUrl).resolve('/api/v1/projects/');
  static Uri get tokenUri => Uri.parse(baseUrl).resolve('/api/v1/auth/token/');
  static Uri get logoutUri =>
      Uri.parse(baseUrl).resolve('/api/v1/auth/logout/');
}
