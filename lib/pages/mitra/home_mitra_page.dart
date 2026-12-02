import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/cart_service.dart';
import '../../services/mitra_dashboard_service.dart';
import '../../services/token_storage.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_design_tokens.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/twfood_ui.dart';
import '../auth/login_page.dart';
import 'daftar_pesanan_mitra_page.dart';
import 'daftar_produk_mitra_page.dart';
import 'daftar_retur_mitra_page.dart';

class HomeMitraPage extends StatefulWidget {
  const HomeMitraPage({super.key});

  @override
  State<HomeMitraPage> createState() => _HomeMitraPageState();
}

class _HomeMitraPageState extends State<HomeMitraPage> {
  late Future<MitraDashboardData> _dashboardFuture;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  void _loadDashboard() {
    _dashboardFuture = MitraDashboardService.fetchDashboard();
  }

  Future<void> _refreshDashboard() async {
    setState(_loadDashboard);
    await _dashboardFuture;
  }

  Future<void> _openReturPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DaftarReturMitraPage()),
    );
    if (!mounted) return;
    setState(_loadDashboard);
  }

  Future<void> _logout() async {
    try {
      await AuthService.logout();
    } catch (e) {
      debugPrint('Logout API gagal: $e');
    } finally {
      await TokenStorage.deleteToken();
      CartService.resetSession();
    }

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  Widget _buildWelcomeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDesignTokens.space5),
      decoration: BoxDecoration(
        gradient: AppColors.bannerGradient,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusLarge),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1FE31E24),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selamat datang, Mitra!',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pantau dan kelola aktivitas operasional TWFOOD.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
  }) {
    return TwfoodSurface(
      padding: const EdgeInsets.all(14),
      radius: AppDesignTokens.radiusMedium,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TwfoodIconBadge(icon: icon, color: color, size: 42, iconSize: 21),
          const SizedBox(height: 12),
          Text(
            value.toString(),
            style: AppTextStyles.headingMedium.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: AppTextStyles.bodySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricGrid(MitraDashboardData data) {
    final metrics = <Widget>[
      _buildMetricCard(
        title: 'Total Pesanan',
        value: data.totalPesanan,
        icon: Icons.shopping_bag_outlined,
        color: AppColors.primary,
      ),
      _buildMetricCard(
        title: 'Sedang Diproses',
        value: data.perluDiproses,
        icon: Icons.pending_actions_rounded,
        color: AppColors.warning,
      ),
      _buildMetricCard(
        title: 'Siap Diserahkan',
        value: data.siapDiserahkan,
        icon: Icons.inventory_2_outlined,
        color: AppColors.secondary,
      ),
      _buildMetricCard(
        title: 'Dalam Pengiriman',
        value: data.dalamPengiriman,
        icon: Icons.local_shipping_outlined,
        color: Colors.blue,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 340 ? 1 : 2;
        final spacing = AppDesignTokens.space3;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: metrics
              .map((metric) => SizedBox(width: itemWidth, child: metric))
              .toList(),
        );
      },
    );
  }

  Widget _buildCountBadge(int count, {bool danger = false}) {
    if (count <= 0) return const SizedBox.shrink();

    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: danger ? AppColors.error : Colors.white,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: danger ? Colors.white : AppColors.primary,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
    int badgeCount = 0,
    bool primary = false,
    bool dangerBadge = false,
  }) {
    final iconColor = primary ? Colors.white : AppColors.primary;

    return Material(
      color: primary ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            border: primary ? null : Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: primary
                      ? Colors.white.withValues(alpha: 0.16)
                      : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 23),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: primary ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: primary
                            ? Colors.white.withValues(alpha: 0.82)
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 8),
                _buildCountBadge(badgeCount, danger: dangerBadge),
              ],
              const SizedBox(width: 5),
              Icon(
                Icons.chevron_right_rounded,
                color: primary ? Colors.white : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard(MitraDashboardData data) {
    return RefreshIndicator(
      onRefresh: _refreshDashboard,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppDesignTokens.space4),
            children: [
              _buildWelcomeBanner(),
              const SizedBox(height: AppDesignTokens.space6),
              const TwfoodSectionHeading(
                title: 'Ringkasan Pesanan',
                subtitle: 'Pantau status pesanan yang sedang berjalan.',
              ),
              const SizedBox(height: AppDesignTokens.space3),
              _buildMetricGrid(data),
              const SizedBox(height: AppDesignTokens.space6),
              const TwfoodSectionHeading(
                title: 'Akses Cepat',
                subtitle: 'Pilih aktivitas yang ingin kamu kelola.',
              ),
              const SizedBox(height: AppDesignTokens.space3),
              _buildActionTile(
                icon: Icons.shopping_bag_outlined,
                title: 'Lihat Semua Pesanan',
                description: 'Periksa dan kelola pesanan pelanggan.',
                badgeCount: data.perluDiproses,
                primary: true,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DaftarPesananMitraPage(),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppDesignTokens.space3),
              _buildActionTile(
                icon: Icons.inventory_2_outlined,
                title: 'Manajemen Produk',
                description: 'Kelola produk dan informasi variannya.',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DaftarProdukMitraPage(),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppDesignTokens.space3),
              _buildActionTile(
                icon: Icons.assignment_return_outlined,
                title: 'Kelola Retur',
                description: 'Periksa pengajuan retur pelanggan.',
                badgeCount: data.returMenungguPersetujuan,
                dangerBadge: true,
                onTap: _openReturPage,
              ),
              const SizedBox(height: AppDesignTokens.space4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(Object error) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDesignTokens.space6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: TwfoodSurface(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TwfoodIconBadge(
                  icon: Icons.cloud_off_outlined,
                  color: AppColors.textSecondary,
                  size: 54,
                  iconSize: 28,
                ),
                const SizedBox(height: AppDesignTokens.space3),
                Text(
                  'Data Dashboard belum dapat dimuat.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headingSmall,
                ),
                const SizedBox(height: AppDesignTokens.space2),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: AppDesignTokens.space4),
                ElevatedButton.icon(
                  onPressed: () => setState(_loadDashboard),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TWFOOD Mitra'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: FutureBuilder<MitraDashboardData>(
        future: _dashboardFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error!);
          }

          final data = snapshot.data;
          if (data == null) {
            return _buildErrorState(
              Exception('Respons dashboard tidak berisi data.'),
            );
          }

          return _buildDashboard(data);
        },
      ),
    );
  }
}
