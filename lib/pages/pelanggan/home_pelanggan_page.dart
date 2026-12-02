import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../models/recipe.dart';
import '../../services/product_service.dart';
import '../../services/recipe_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'outlet_page.dart';
import 'product_detail_page.dart';
import 'product_page.dart';
import 'profile_page.dart';
import 'recipe_detail_page.dart';
import 'recipe_page.dart';
import 'cart_page.dart';
import 'order_history_page.dart';
import 'notifikasi_page.dart';
import '../../config/api_config.dart';
import '../../utils/product_image_url.dart';

// Alamat backend Laravel. Dipakai untuk melengkapi URL foto kalau API
// hanya mengirim path (contoh: "produk/abc.jpg"). Sesuaikan jika berbeda.
class HomePelangganPage extends StatefulWidget {
  const HomePelangganPage({super.key});

  @override
  State<HomePelangganPage> createState() => _HomePelangganPageState();
}

class _HomePelangganPageState extends State<HomePelangganPage> {
  int _selectedIndex = 0;
  late Future<List<Product>> _productsFuture;
  late Future<List<Recipe>> _recipesFuture;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  void _loadHomeData() {
    _productsFuture = ProductService.getProducts();
    _recipesFuture = RecipeService.getRecipes();
  }

  // Pindah ke tab: 0 Home, 1 Produk, 2 Pesanan, 3 Keranjang, 4 Resep, 5 Profil.
  void _goTo(int index) => setState(() => _selectedIndex = index);

  Future<void> _refreshHome() async {
    setState(_loadHomeData);
    await Future.wait([_productsFuture, _recipesFuture]);
  }

  @override
  Widget build(BuildContext context) {
    // Di layar lebar (Chrome layar penuh) isi dibatasi selebar HP supaya
    // tampilannya sama seperti di Android dan tidak melebar.
    return Scaffold(
      backgroundColor: const Color(0xFFEFE8DD),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: [
                    _buildHomeContent(),
                    const ProductPage(),
                    const OrderHistoryPage(),
                    const CartPage(),
                    const RecipePage(),
                    const ProfilePage(),
                  ],
                ),
              ),
              _buildBottomNav(),
            ],
          ),
        ),
      ),
    );
  }

  // Menu bawah buatan sendiri: ikon di atas, nama menu di bawah ikon.
  Widget _buildBottomNav() {
    const items = [
      (Icons.home_outlined, Icons.home_rounded, 'Home'),
      (Icons.shopping_bag_outlined, Icons.shopping_bag_rounded, 'Produk'),
      (Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Pesanan'),
      (Icons.shopping_cart_outlined, Icons.shopping_cart_rounded, 'Keranjang'),
      (Icons.menu_book_outlined, Icons.menu_book_rounded, 'Resep'),
      (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A2B2622),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _goTo(i),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 56,
                          height: 30,
                          decoration: BoxDecoration(
                            color: _selectedIndex == i
                                ? AppColors.primarySoft
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            _selectedIndex == i ? items[i].$2 : items[i].$1,
                            size: 23,
                            color: _selectedIndex == i
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[i].$3,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: _selectedIndex == i
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: _selectedIndex == i
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Label kecil berbentuk pil (dipakai di banner, kartu produk, dan kartu resep).
  Widget _pill({
    required Color color,
    required EdgeInsetsGeometry padding,
    required Widget child,
    double radius = 20,
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
  }

  // Memberi jarak kiri-kanan untuk bagian yang tidak scroll menyamping.
  Widget _pad(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: child,
  );

  Widget _buildHomeContent() {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.secondarySoft,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        toolbarHeight: 66,
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/logo.png',
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    gradient: AppColors.bannerGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.restaurant_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Selamat datang di',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                ShaderMask(
                  shaderCallback: (rect) =>
                      AppColors.bannerGradient.createShader(rect),
                  child: const Text(
                    'TWFOOD',
                    style: TextStyle(
                      fontSize: 21,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: IconButton(
              tooltip: 'Notifikasi',
              icon: const Icon(Icons.notifications_none_rounded),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotifikasiPage()),
                );
              },
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.secondarySoft, AppColors.background],
            stops: [0.0, 0.25],
          ),
        ),
        child: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: _refreshHome,
            color: AppColors.primary,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 28),
              children: [
                _pad(_buildHeroBanner()),
                const SizedBox(height: 14),
                _pad(_buildMenuStrip()),
                const SizedBox(height: 32),
                _buildProductSection(),
                const SizedBox(height: 30),
                _buildRecipeSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _decorCircle(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }

  // Banner penuh selebar layar (rata kiri-kanan).
  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33E31E24),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(gradient: AppColors.bannerGradient),
          child: InkWell(
            onTap: () => _goTo(1),
            child: Stack(
              children: [
                Positioned(
                  right: -36,
                  top: -36,
                  child: _decorCircle(150, 0.15),
                ),
                Positioned(
                  right: 40,
                  bottom: -56,
                  child: _decorCircle(130, 0.10),
                ),
                Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _pill(
                        color: Colors.white.withValues(alpha: 0.22),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        radius: 30,
                        child: const Text(
                          'SELAMAT DATANG',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      const Text(
                        'Nikmati pilihan\nproduk TWFOOD',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Temukan produk dan inspirasi resep untuk menemani harimu.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _pill(
                        color: Colors.white,
                        padding: const EdgeInsets.fromLTRB(18, 11, 12, 11),
                        radius: 30,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Belanja Sekarang',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Satu baris panjang berisi empat pintasan: Resep, Outlet, Pesanan, Keranjang.
  Widget _buildMenuStrip() {
    final items = <(IconData, String, Color, Color, VoidCallback)>[
      (
        Icons.menu_book_rounded,
        'Resep',
        const Color(0xFFC98A00),
        AppColors.accentSoft,
        () => _goTo(4),
      ),
      (
        Icons.storefront_rounded,
        'Outlet',
        AppColors.primary,
        AppColors.primarySoft,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OutletPage()),
        ),
      ),
      (
        Icons.receipt_long_rounded,
        'Pesanan',
        AppColors.secondary,
        AppColors.secondarySoft,
        () => _goTo(2),
      ),
      (
        Icons.shopping_cart_rounded,
        'Keranjang',
        AppColors.success,
        const Color(0xFFE3F4EA),
        () => _goTo(3),
      ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          for (final item in items)
            _stripItem(item.$1, item.$2, item.$3, item.$4, item.$5),
        ],
      ),
    );
  }

  Widget _stripItem(
    IconData icon,
    String label,
    Color warnaIkon,
    Color warnaLatar,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: warnaLatar,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: warnaIkon, size: 26),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Kerangka satu bagian Home: judul + (memuat / gagal / kosong / isi).
  Widget _buildSection<T>({
    required String title,
    required String subtitle,
    required int seeAllTab,
    required Future<List<T>> future,
    required int limit,
    required double loadingHeight,
    required String errorText,
    required String emptyText,
    required Widget Function(List<T> items) builder,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pad(
          _buildSectionHeader(
            title: title,
            subtitle: subtitle,
            onSeeAll: () => _goTo(seeAllTab),
          ),
        ),
        const SizedBox(height: 14),
        FutureBuilder<List<T>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _loadingBox(loadingHeight);
            }
            if (snapshot.hasError) return _pad(_buildErrorPreview(errorText));

            final items = (snapshot.data ?? <T>[]).take(limit).toList();
            if (items.isEmpty) return _pad(_buildEmptyPreview(emptyText));

            return builder(items);
          },
        ),
      ],
    );
  }

  Widget _buildProductSection() {
    return _buildSection<Product>(
      title: 'Produk TWFOOD',
      subtitle: 'Pilihan produk untuk kamu.',
      seeAllTab: 1,
      future: _productsFuture,
      limit: 8,
      loadingHeight: 200,
      errorText: 'Gagal mengambil data produk.',
      emptyText: 'Belum ada produk tersedia.',
      builder: (products) {
        // Produk disusun 2 kolom dan ikut scroll ke bawah bersama halaman.
        final rows = <Widget>[];
        for (var i = 0; i < products.length; i += 2) {
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildProductCard(products[i])),
                const SizedBox(width: 14),
                Expanded(
                  child: i + 1 < products.length
                      ? _buildProductCard(products[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          );
          rows.add(const SizedBox(height: 18));
        }
        return _pad(Column(children: rows));
      },
    );
  }

  // Kartu produk: foto besar, harga di atas foto, nama di bawah.
  Widget _buildProductCard(Product product) {
    final variants = product.varian.where((item) => item.statusAktif).toList();
    final startingPrice = _startingPrice(product);

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailPage(productId: product.idProduk),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppColors.softShadow,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _networkImage(
                    product.fotoProduk,
                    fallbackIcon: Icons.fastfood_outlined,
                    isProduct: true,
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: _pill(
                      color: Colors.white.withValues(alpha: 0.95),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      child: Text(
                        '${variants.length} varian',
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  if (startingPrice != null)
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: _pill(
                        color: const Color(0xE62B2622),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        child: Text(
                          _formatRupiah(startingPrice),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              product.namaProduk,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 25000 -> "Rp 25.000"
  String _formatRupiah(int value) {
    final digits = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $digits';
  }

  int? _startingPrice(Product product) {
    final prices = product.varian
        .where((variant) => variant.statusAktif)
        .expand((variant) => variant.daftarHarga)
        .where((price) => price.statusAktif)
        .map((price) => price.harga)
        .toList();
    if (prices.isEmpty) return null;
    prices.sort();
    return prices.first;
  }

  Widget _buildRecipeSection() {
    return _buildSection<Recipe>(
      title: 'Inspirasi Resep',
      subtitle: 'Ide sajian dari produk TWFOOD.',
      seeAllTab: 4,
      future: _recipesFuture,
      limit: 6,
      loadingHeight: 180,
      errorText: 'Gagal mengambil data resep.',
      emptyText: 'Belum ada resep tersedia.',
      builder: (recipes) => SizedBox(
        height: 200,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
          itemCount: recipes.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (context, index) => _buildRecipeCard(recipes[index]),
        ),
      ),
    );
  }

  // Kartu resep: foto penuh dengan judul di atas lapisan gelap.
  Widget _buildRecipeCard(Recipe recipe) {
    return SizedBox(
      width: 236,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: AppColors.softShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RecipeDetailPage(recipeId: recipe.idResep),
                ),
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                _networkImage(
                  recipe.foto,
                  fallbackIcon: Icons.menu_book_outlined,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xCC1A1410)],
                      stops: [0.35, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.judul,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _pill(
                        color: AppColors.accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Lihat resep',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: AppColors.textPrimary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
    required VoidCallback onSeeAll,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 5,
          height: 38,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.primary, AppColors.secondary],
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.headingMedium),
              const SizedBox(height: 3),
              Text(subtitle, style: AppTextStyles.bodySmall),
            ],
          ),
        ),
        TextButton(
          onPressed: onSeeAll,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Lihat semua'),
              SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, size: 18),
            ],
          ),
        ),
      ],
    );
  }

  // Melengkapi URL foto: kalau API hanya mengirim path (mis. "produk/a.jpg"),
  // diubah menjadi "http://.../storage/produk/a.jpg".

  String _resolveImageUrl(String url) {
    final u = url.trim();

    if (u.startsWith('http://') || u.startsWith('https://')) {
      return u;
    }

    final backendOrigin = Uri.parse(ApiConfig.baseUrl).origin;
    final path = u.startsWith('/') ? u.substring(1) : u;

    if (path.startsWith('storage/')) {
      return '$backendOrigin/$path';
    }

    return '$backendOrigin/storage/$path';
  }

  Widget _networkImage(
    String? url, {
    required IconData fallbackIcon,
    bool isProduct = false,
  }) {
    if (url == null || url.trim().isEmpty) {
      return _imageFallback(fallbackIcon);
    }
    return Image.network(
      isProduct ? ProductImageUrl.resolve(url) : _resolveImageUrl(url),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      // Cadangan untuk Chrome (web) bila foto terhalang aturan CORS.
      webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
      errorBuilder: (_, _, _) => _imageFallback(fallbackIcon),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: AppColors.primarySoft,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        );
      },
    );
  }

  // Placeholder bermerek: gradasi lembut dengan logo TWFOOD.
  Widget _imageFallback(IconData icon) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primarySoft, AppColors.secondarySoft],
        ),
      ),
      alignment: Alignment.center,
      child: Opacity(
        opacity: 0.85,
        child: ClipOval(
          child: Image.asset(
            'assets/images/logo.png',
            width: 54,
            height: 54,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                Icon(icon, size: 38, color: AppColors.primary),
          ),
        ),
      ),
    );
  }

  Widget _loadingBox(double height) => SizedBox(
    height: height,
    child: const Center(
      child: CircularProgressIndicator(color: AppColors.primary),
    ),
  );

  // Kotak putih bergaris untuk pesan kosong atau gagal.
  Widget _previewBox(double padding, Widget child) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _buildEmptyPreview(String message) {
    return _previewBox(20, Text(message, style: AppTextStyles.bodySmall));
  }

  Widget _buildErrorPreview(String message) {
    return _previewBox(
      18,
      Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: AppTextStyles.bodySmall)),
        ],
      ),
    );
  }
}
