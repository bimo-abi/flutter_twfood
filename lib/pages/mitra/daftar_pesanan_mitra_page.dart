import 'package:flutter/material.dart';

import '../../models/mitra_pesanan.dart';
import '../../services/mitra_pesanan_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_design_tokens.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/twfood_ui.dart';
import 'detail_pesanan_mitra_page.dart';

class DaftarPesananMitraPage extends StatefulWidget {
  const DaftarPesananMitraPage({super.key});

  @override
  State<DaftarPesananMitraPage> createState() => _DaftarPesananMitraPageState();
}

class _DaftarPesananMitraPageState extends State<DaftarPesananMitraPage> {
  static const _statusFilters = <String, String>{
    'Semua status': '',
    'Menunggu pembayaran': 'menunggu_pembayaran',
    'Sedang diproses': 'sedang_diproses',
    'Siap dikirim': 'siap_dikirim',
    'Siap diambil': 'siap_diambil',
    'Dalam pengiriman': 'dalam_pengiriman',
    'Selesai': 'diterima',
  };

  String _selectedStatus = '';
  String _selectedType = '';
  int _page = 1;
  bool _loadingMore = false;
  bool _hasMore = true;
  bool _initialLoading = true;
  String? _error;
  final List<MitraPesanan> _orders = [];
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadOrders(reset: true);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 250 &&
        !_loadingMore &&
        _hasMore &&
        !_initialLoading) {
      _loadOrders();
    }
  }

  Future<void> _loadOrders({bool reset = false}) async {
    if (_loadingMore || (_initialLoading && !reset)) return;

    setState(() {
      if (reset) {
        _initialLoading = true;
        _error = null;
        _page = 1;
        _hasMore = true;
        _orders.clear();
      } else {
        _loadingMore = true;
      }
    });

    try {
      final result = await MitraPesananService.fetchPesanan(
        page: _page,
        status: _selectedStatus,
        jenisPemenuhan: _selectedType,
      );

      if (!mounted) return;
      setState(() {
        _orders.addAll(result.pesanan);
        _page = result.currentPage + 1;
        _hasMore = result.currentPage < result.lastPage;
        _initialLoading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _initialLoading = false;
        _loadingMore = false;
      });
    }
  }

  String _statusLabel(String status) => status.replaceAll('_', ' ');

  Color _statusColor(String status) {
    switch (status) {
      case 'diterima':
      case 'selesai':
      case 'pesanan_diambil':
        return AppColors.success;
      case 'dibatalkan':
        return AppColors.error;
      case 'sedang_diproses':
        return AppColors.warning;
      case 'siap_dikirim':
      case 'siap_diambil':
        return AppColors.secondary;
      case 'dalam_pengiriman':
        return Colors.blue;
      default:
        return AppColors.textSecondary;
    }
  }

  String _rupiah(dynamic value) {
    final amount = int.tryParse(value?.toString() ?? '') ?? 0;
    return 'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')}';
  }

  Widget _orderCard(MitraPesanan order) {
    final color = _statusColor(order.status);
    final isPo = order.isPreOrder;

    return TwfoodSurface(
      padding: EdgeInsets.zero,
      radius: AppDesignTokens.radiusMedium,
      margin: const EdgeInsets.only(bottom: AppDesignTokens.space3),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetailPesananMitraPage(idPesanan: order.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(AppDesignTokens.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(order.nomor, style: AppTextStyles.headingSmall),
                  ),
                  _typeBadge(isPo),
                ],
              ),
              const SizedBox(height: AppDesignTokens.space3),
              Text(
                order.namaPelanggan,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppDesignTokens.space2),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TwfoodStatusBadge(
                    label: _statusLabel(order.status),
                    color: color,
                  ),
                  Text(
                    order.jenisPesanan.replaceAll('_', ' '),
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: AppDesignTokens.space3),
              const Divider(height: 1),
              const SizedBox(height: AppDesignTokens.space3),
              Row(
                children: [
                  const Icon(
                    Icons.payments_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 7),
                  Text('Total pesanan', style: AppTextStyles.bodySmall),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      _rupiah(order.getValue('total_pesanan')),
                      textAlign: TextAlign.end,
                      style: AppTextStyles.headingSmall.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              if (isPo && order.getValue('estimasi_selesai') != null) ...[
                const SizedBox(height: AppDesignTokens.space2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.event_outlined,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Estimasi pemenuhan: ${order.getValue('estimasi_selesai')}',
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeBadge(bool isPo) {
    final color = isPo ? AppColors.warning : AppColors.secondary;
    return TwfoodStatusBadge(
      label: isPo ? 'PRE-ORDER' : 'REGULER',
      color: color,
      fontSize: 10,
    );
  }

  Widget _filterDropdown({
    required String label,
    required String selected,
    required Map<String, String> options,
    required IconData icon,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDesignTokens.space3,
          vertical: AppDesignTokens.space3,
        ),
      ),
      items: options.entries
          .map(
            (entry) => DropdownMenuItem<String>(
              value: entry.value,
              child: Text(entry.key, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (value) {
        if (value != null && value != selected) onChanged(value);
      },
    );
  }

  Widget _buildOrderFilters() {
    final hasActiveFilter =
        _selectedType.isNotEmpty || _selectedStatus.isNotEmpty;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDesignTokens.space4,
            AppDesignTokens.space3,
            AppDesignTokens.space4,
            0,
          ),
          child: TwfoodSurface(
            padding: const EdgeInsets.all(AppDesignTokens.space4),
            radius: AppDesignTokens.radiusLarge,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.filter_list_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: AppDesignTokens.space2),
                    Expanded(
                      child: Text(
                        'Filter pesanan',
                        style: AppTextStyles.headingSmall,
                      ),
                    ),
                    if (hasActiveFilter)
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _selectedType = '';
                            _selectedStatus = '';
                          });
                          _loadOrders(reset: true);
                        },
                        icon: const Icon(Icons.restart_alt_rounded, size: 17),
                        label: const Text('Atur ulang'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppDesignTokens.space2),
                Text(
                  'Pilih jenis dan status untuk menyaring pesanan yang ditampilkan.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppDesignTokens.space3),
                _filterDropdown(
                  label: 'Jenis pesanan',
                  selected: _selectedType,
                  icon: Icons.shopping_bag_outlined,
                  options: const {
                    'Semua jenis pesanan': '',
                    'Reguler': 'reguler',
                    'Pre-Order': 'pre_order',
                  },
                  onChanged: (value) {
                    setState(() => _selectedType = value);
                    _loadOrders(reset: true);
                  },
                ),
                const SizedBox(height: AppDesignTokens.space3),
                _filterDropdown(
                  label: 'Status pesanan',
                  selected: _selectedStatus,
                  icon: Icons.pending_actions_outlined,
                  options: _statusFilters,
                  onChanged: (value) {
                    setState(() => _selectedStatus = value);
                    _loadOrders(reset: true);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppDesignTokens.space6),
      children: [
        const SizedBox(height: 80),
        const TwfoodIconBadge(
          icon: Icons.cloud_off_outlined,
          color: AppColors.textSecondary,
          size: 54,
          iconSize: 28,
        ),
        const SizedBox(height: AppDesignTokens.space3),
        Text(
          'Daftar pesanan belum dapat dimuat.',
          textAlign: TextAlign.center,
          style: AppTextStyles.headingSmall,
        ),
        const SizedBox(height: AppDesignTokens.space2),
        Text(
          _error ?? 'Terjadi kesalahan saat mengambil data.',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall,
        ),
        const SizedBox(height: AppDesignTokens.space4),
        Center(
          child: ElevatedButton.icon(
            onPressed: () => _loadOrders(reset: true),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba Lagi'),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppDesignTokens.space6),
      children: const [
        SizedBox(height: 100),
        TwfoodIconBadge(
          icon: Icons.receipt_long_outlined,
          color: AppColors.textSecondary,
          size: 58,
          iconSize: 30,
        ),
        SizedBox(height: AppDesignTokens.space3),
        Center(
          child: Text('Belum ada pesanan.', style: AppTextStyles.bodyMedium),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Pesanan')),
      body: Column(
        children: [
          _buildOrderFilters(),
          Expanded(
            child: _initialLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null && _orders.isEmpty
                ? _buildErrorState()
                : RefreshIndicator(
                    onRefresh: () => _loadOrders(reset: true),
                    child: _orders.isEmpty
                        ? _buildEmptyState()
                        : Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 620),
                              child: ListView.builder(
                                controller: _scrollController,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(
                                  AppDesignTokens.space4,
                                ),
                                itemCount:
                                    _orders.length + (_loadingMore ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index >= _orders.length) {
                                    return const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }
                                  return _orderCard(_orders[index]);
                                },
                              ),
                            ),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
