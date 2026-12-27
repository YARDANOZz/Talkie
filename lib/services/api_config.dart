// ignore_for_file: camel_case_types

class ApiConfig {
  ApiConfig._();

  static const String _defaultBaseUrl =
      'https://talkie-database-production.up.railway.app/api';

  /// Override saat build/run:
  /// flutter run --dart-define=TALKIE_API_URL=https://domain-anda/api
  static const String _envBaseUrl = String.fromEnvironment(
    'TALKIE_API_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    final raw = _envBaseUrl.trim().isNotEmpty
        ? _envBaseUrl.trim()
        : _defaultBaseUrl;
    return raw.replaceFirst(RegExp(r'/+$'), '');
  }

  static String get serverOrigin {
    final url = baseUrl;
    if (url.endsWith('/api')) {
      return url.substring(0, url.length - 4);
    }
    return url;
  }

  static String? resolveMediaUrl(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    var trimmed = path.trim();
    if (trimmed.startsWith('/uploads/avatars/')) {
      final filename = trimmed.split('/').last;
      trimmed = '/api/avatars/$filename';
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '$serverOrigin$trimmed';
    }
    return '$serverOrigin/$trimmed';
  }
}
