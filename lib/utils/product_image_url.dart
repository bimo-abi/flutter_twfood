import '../config/api_config.dart';

/// Mengubah path foto_produk Laravel menjadi URL endpoint media yang publik.
/// Mendukung path products/nama-file, storage/products/nama-file,
/// serta URL lama yang memuat segmen products/nama-file.
class ProductImageUrl {
  static String resolve(String? imagePath) {
    final value = imagePath?.trim() ?? '';
    if (value.isEmpty) return '';

    final parsed = Uri.tryParse(value);
    String? filename;

    if (parsed != null && parsed.hasScheme) {
      final segments = parsed.pathSegments;
      final index = segments.lastIndexOf('products');
      if (index < 0 || index + 1 >= segments.length) return value;
      filename = segments[index + 1];
    } else {
      final segments = value
          .split('/')
          .where((segment) => segment.isNotEmpty)
          .toList();
      final index = segments.lastIndexOf('products');
      if (index >= 0 && index + 1 < segments.length) {
        filename = segments[index + 1];
      } else if (segments.length == 1) {
        filename = segments.single;
      } else {
        return '';
      }
    }

    if (!RegExp(
      r'^[A-Za-z0-9][A-Za-z0-9._-]*\.(png|jpe?g|webp)$',
      caseSensitive: false,
    ).hasMatch(filename)) {
      return '';
    }

    final baseUri = Uri.parse(ApiConfig.baseUrl);
    final baseSegments = baseUri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .toList();
    if (baseSegments.isNotEmpty && baseSegments.last.toLowerCase() == 'api') {
      baseSegments.removeLast();
    }

    return baseUri
        .replace(
          pathSegments: [...baseSegments, 'api', 'media', 'products', filename],
          query: null,
          fragment: null,
        )
        .toString();
  }
}
