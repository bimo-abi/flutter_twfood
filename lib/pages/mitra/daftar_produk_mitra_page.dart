import 'package:flutter/material.dart';

import '../../utils/product_image_url.dart';
import '../../models/product.dart';
import '../../services/mitra_produk_service.dart';
import '../../theme/app_colors.dart';
import 'detail_produk_mitra_page.dart';
import 'form_produk_mitra_page.dart';

class DaftarProdukMitraPage extends StatefulWidget {
  const DaftarProdukMitraPage({super.key});

  @override
  State<DaftarProdukMitraPage> createState() => _DaftarProdukMitraPageState();
}

class _DaftarProdukMitraPageState extends State<DaftarProdukMitraPage> {
  String _filter = 'semua';
  late Future<List<Product>> _future;
  final Set<int> _updatingProductIds = <int>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = MitraProdukService.getProducts(status: _filter);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  Future<void> _openForm([Product? product]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormProdukMitraPage(product: product)),
    );
    if (changed == true && mounted) setState(_load);
  }

  Future<void> _openDetail(Product product) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => DetailProdukMitraPage(productId: product.idProduk),
      ),
    );
    if (changed == true && mounted) setState(_load);
  }

  Future<void> _toggleProductStatus(Product product) async {
    final action = product.statusAktif ? 'menonaktifkan' : 'mengaktifkan';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          '${product.statusAktif ? 'Nonaktifkan' : 'Aktifkan'} produk?',
        ),
        content: Text(
          'Apakah kamu yakin ingin $action produk "${product.namaProduk}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, lanjutkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _updatingProductIds.add(product.idProduk));
    try {
      await MitraProdukService.toggleStatus(product.idProduk);
      if (!mounted) return;
      setState(_load);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Produk berhasil ${product.statusAktif ? 'dinonaktifkan' : 'diaktifkan'}.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() => _updatingProductIds.remove(product.idProduk));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manajemen Produk')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filter status produk',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: 'semua',
                        label: Text('Semua'),
                        icon: Icon(Icons.inventory_2_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: 'aktif',
                        label: Text('Aktif'),
                        icon: Icon(Icons.check_circle_outline, size: 16),
                      ),
                      ButtonSegment(
                        value: 'nonaktif',
                        label: Text('Nonaktif'),
                        icon: Icon(Icons.visibility_off_outlined, size: 16),
                      ),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (value) => setState(() {
                      _filter = value.first;
                      _load();
                    }),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  switch (_filter) {
                    'aktif' => 'Menampilkan produk yang berstatus aktif.',
                    'nonaktif' => 'Menampilkan produk yang berstatus nonaktif.',
                    _ =>
                      'Menampilkan semua produk, baik aktif maupun nonaktif.',
                  },
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _MessageState(
                    message: snapshot.error.toString(),
                    buttonText: 'Coba Lagi',
                    onPressed: () => setState(_load),
                  );
                }
                final products = snapshot.data ?? [];
                if (products.isEmpty) {
                  return const _MessageState(
                    message: 'Belum ada produk pada kategori ini.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final product = products[index];
                      final isUpdating = _updatingProductIds.contains(
                        product.idProduk,
                      );
                      return Card(
                        elevation: 0,
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: _ProductThumbnail(
                                  path: product.fotoProduk,
                                ),
                                title: Text(
                                  product.namaProduk,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Text(
                                    '${product.varian.length} varian • ${product.statusAktif ? 'Aktif' : 'Nonaktif'}',
                                  ),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _openDetail(product),
                              ),
                              const Divider(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      product.statusAktif
                                          ? 'Produk sedang aktif'
                                          : 'Produk sedang nonaktif',
                                      style: TextStyle(
                                        color: product.statusAktif
                                            ? AppColors.success
                                            : AppColors.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: isUpdating
                                        ? null
                                        : () => _toggleProductStatus(product),
                                    icon: isUpdating
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Icon(
                                            product.statusAktif
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            size: 18,
                                          ),
                                    label: Text(
                                      product.statusAktif
                                          ? 'Nonaktifkan'
                                          : 'Aktifkan',
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: product.statusAktif
                                          ? AppColors.error
                                          : AppColors.success,
                                      // Batasi ukuran tombol agar tidak meminta
                                      // lebar tak terhingga di dalam Row.
                                      minimumSize: const Size(0, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({this.path});
  final String? path;

  @override
  Widget build(BuildContext context) {
    final imageUrl = ProductImageUrl.resolve(path);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 62,
        height: 62,
        color: AppColors.background,
        child: imageUrl.isEmpty
            ? const Icon(
                Icons.fastfood_outlined,
                color: AppColors.textSecondary,
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.fastfood_outlined),
              ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.message, this.buttonText, this.onPressed});
  final String message;
  final String? buttonText;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            size: 42,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (buttonText != null && onPressed != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onPressed, child: Text(buttonText!)),
          ],
        ],
      ),
    ),
  );
}
