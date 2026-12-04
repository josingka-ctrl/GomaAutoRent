import '../config/api_config.dart';

Uri? photoUri(dynamic value) {
  final path = value?.toString().trim() ?? '';

  if (path.isEmpty) return null;

  final uri = Uri.tryParse(path);

  if (uri == null) return null;
  if (uri.hasScheme) return uri;

  return Uri.parse(ApiConfig.baseUrl).resolve(
    path.startsWith('/') ? path : '/$path',
  );
}
