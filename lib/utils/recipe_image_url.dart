import '../config/api_config.dart';

/// Mengubah nilai `foto` resep dari Laravel menjadi alamat gambar lengkap.
/// Contoh: "recipes/abc.jpg" -> "http://127.0.0.1:8000/storage/recipes/abc.jpg".
/// Alamat yang sudah lengkap (http/https) tidak diubah.
class RecipeImageUrl {
  static String resolve(String? imagePath) {
    final path = imagePath?.trim() ?? '';
    if (path.isEmpty) return '';

    final uri = Uri.tryParse(path);
    if (uri != null && uri.hasScheme) return path;

    final segments = path
        .split('/')
        .where((segment) => segment.isNotEmpty && segment != '.')
        .toList();

    if (segments.isEmpty || segments.contains('..')) return '';

    // Path dari Laravel bisa sudah diawali "storage/"; jangan dobel.
    if (segments.first.toLowerCase() == 'storage') {
      segments.removeAt(0);
    }
    if (segments.isEmpty) return '';

    // baseUrl API biasanya berakhir dengan /api. Hapus segmen itu agar
    // alamat gambar menuju /storage/..., bukan ke API.
    final baseUri = Uri.parse(ApiConfig.baseUrl);
    final baseSegments = baseUri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .toList();
    if (baseSegments.isNotEmpty && baseSegments.last.toLowerCase() == 'api') {
      baseSegments.removeLast();
    }

    return baseUri
        .replace(
          pathSegments: [...baseSegments, 'storage', ...segments],
          query: null,
          fragment: null,
        )
        .toString();
  }
}