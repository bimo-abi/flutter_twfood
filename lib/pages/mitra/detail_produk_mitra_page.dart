import 'package:flutter/material.dart';

import '../../widgets/twfood_ui.dart';

import '../../utils/product_image_url.dart';
import '../../models/product.dart';
import '../../services/mitra_produk_service.dart';
import '../../services/mitra_varian_service.dart';
import '../../theme/app_colors.dart';
import 'form_produk_mitra_page.dart';
import 'daftar_varian_mitra_page.dart';

class DetailProdukMitraPage extends StatefulWidget {
  const DetailProdukMitraPage({super.key, required this.productId});
  final int productId;

  @override
  State<DetailProdukMitraPage> createState() => _DetailProdukMitraPageState();
}

class _DetailProdukMitraPageState extends State<DetailProdukMitraPage> {
  late Future<Product> _future;
  final Set<int> _updatingVariantIds = <int>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _future = MitraProdukService.getProduct(widget.productId);

  Future<void> _edit(Product product) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormProdukMitraPage(product: product)),
    );
    if (changed == true && mounted) {
      setState(_load);
      Navigator.pop(context, true);
    }
  }

  Future<void> _toggleVariant(ProductVariant variant) async {
    final action = variant.statusAktif ? 'menonaktifkan' : 'mengaktifkan';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          '${variant.statusAktif ? 'Nonaktifkan' : 'Aktifkan'} varian?',
        ),
        content: Text(
          'Apakah kamu yakin ingin $action varian "${variant.namaVarian}"?',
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
    setState(() => _updatingVariantIds.add(variant.idVarian));
    try {
      await MitraVarianService.toggleVariant(variant.idVarian);
      if (!mounted) return;
      setState(_load);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Varian berhasil ${variant.statusAktif ? 'dinonaktifkan' : 'diaktifkan'}.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() => _updatingVariantIds.remove(variant.idVarian));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: FutureBuilder<Product>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      snapshot.error?.toString() ?? 'Produk tidak ditemukan.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => setState(_load),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
          final product = snapshot.data!;
          return TwfoodPageFrame(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _ProductImage(path: product.fotoProduk),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.namaProduk,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    _StatusPill(active: product.statusAktif),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  product.deskripsi?.isNotEmpty == true
                      ? product.deskripsi!
                      : 'Belum ada deskripsi produk.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 22),
                Text(
                  'Ringkasan Varian',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                if (product.varian.isEmpty)
                  const Text(
                    'Belum ada varian. Pengelolaan varian akan tersedia pada Stage 7B.',
                  )
                else
                  ...product.varian.map((variant) {
                    final isUpdating = _updatingVariantIds.contains(
                      variant.idVarian,
                    );
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    variant.namaVarian,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                _StatusPill(active: variant.statusAktif),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Stok: ${variant.stok} ${variant.satuanJual ?? ''} • ${variant.daftarHarga.where((p) => p.statusAktif).length} harga aktif',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: isUpdating
                                    ? null
                                    : () => _toggleVariant(variant),
                                icon: isUpdating
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(
                                        variant.statusAktif
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                      ),
                                label: Text(
                                  variant.statusAktif
                                      ? 'Nonaktifkan Varian'
                                      : 'Aktifkan Varian',
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: variant.statusAktif
                                      ? AppColors.error
                                      : AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: () async {
                    await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DaftarVarianMitraPage(
                          productId: product.idProduk,
                          productName: product.namaProduk,
                        ),
                      ),
                    );
                    if (mounted) setState(_load);
                  },
                  icon: const Icon(Icons.tune),
                  label: const Text('Kelola Varian & Harga'),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => _edit(product),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah Informasi Produk'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({this.path});
  final String? path;
  @override
  Widget build(BuildContext context) {
    final url = ProductImageUrl.resolve(path);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 220,
        color: AppColors.background,
        child: url.isEmpty
            ? const Icon(
                Icons.fastfood_outlined,
                size: 64,
                color: AppColors.textSecondary,
              )
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.fastfood_outlined, size: 64),
              ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.active});
  final bool active;
  @override
  Widget build(BuildContext context) => TwfoodStatusBadge(
    label: active ? 'Aktif' : 'Nonaktif',
    color: active ? AppColors.success : AppColors.textSecondary,
    fontSize: 12,
  );
}
