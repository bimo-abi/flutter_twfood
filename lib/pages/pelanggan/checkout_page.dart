import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/address.dart';
import '../../models/cart_item.dart';
import '../../models/outlet.dart';
import '../../services/auth_service.dart';
import '../../services/cart_service.dart';
import '../../services/order_service.dart';
import '../../services/payment_service.dart';
import '../../services/outlet_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'address_selection_page.dart';
import 'order_success_page.dart';

class CheckoutPage extends StatefulWidget {
  final Address? initialAddress;
  final List<CartItem>? initialItems;
  final String initialOrderType;
  final bool clearCartOnSuccess;

  const CheckoutPage({
    super.key,
    this.initialAddress,
    this.initialItems,
    this.initialOrderType = 'reguler',
    this.clearCartOnSuccess = false,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const String _delivery = 'delivery';
  static const String _pickup = 'pickup';
  static const String _preOrder = 'pre_order';

  final TextEditingController _noteController = TextEditingController();

  String _fulfillmentMethod = _delivery;
  late String _orderType;
  List<CartItem> get _checkoutItems =>
      widget.initialItems ?? CartService.items;
  Address? _selectedAddress;
  Outlet? _selectedOutlet;
  late Future<List<Outlet>> _outletsFuture;
  late Future<bool> _preOrderEligibilityFuture;
  late Future<bool> _dpEligibilityFuture;
  String _paymentType = 'penuh';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedAddress = widget.initialAddress;
    _orderType = widget.initialOrderType;
    _outletsFuture = OutletService.getOutlets();
    _preOrderEligibilityFuture = _checkPreOrderEligibility();
    _dpEligibilityFuture = _checkDpEligibility();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<bool> _checkPreOrderEligibility() async {
    try {
      final response = await AuthService.me();
      if (response.statusCode != 200) return false;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> ||
          decoded['data'] is! Map<String, dynamic>) {
        return false;
      }

      final user = decoded['data'] as Map<String, dynamic>;
      final customerType = user['jenis_pelanggan']?.toString();
      final verificationStatus = user['status_verifikasi']?.toString();

      if (!['toko', 'horeca'].contains(customerType) ||
          verificationStatus != 'disetujui') {
        return false;
      }

      final items = _checkoutItems;
      if (items.isEmpty) return false;

      return items.every(
        (item) => item.variant.tersediaPreOrder && _isPreOrderPeriodOpen(item),
      );
    } catch (_) {
      // Kegagalan pemeriksaan hanya menyembunyikan pilihan pre-order.
      // Pembuatan pesanan reguler tetap dapat dilanjutkan.
      return false;
    }
  }

  Future<bool> _checkDpEligibility() async {
    try {
      final response = await AuthService.me();
      if (response.statusCode != 200) return false;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> ||
          decoded['data'] is! Map<String, dynamic>) {
        return false;
      }

      final user = decoded['data'] as Map<String, dynamic>;
      return ['toko', 'horeca'].contains(user['jenis_pelanggan']?.toString()) &&
          user['status_verifikasi']?.toString() == 'disetujui';
    } catch (_) {
      return false;
    }
  }

  bool _isPreOrderPeriodOpen(CartItem item) {
    final start = item.variant.tanggalMulaiPreOrder;
    final end = item.variant.tanggalSelesaiPreOrder;
    if (start == null || end == null) return false;

    final localStart = start.toLocal();
    final localEnd = end.toLocal();
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final startDate = DateTime(
      localStart.year,
      localStart.month,
      localStart.day,
    );
    final endDate = DateTime(localEnd.year, localEnd.month, localEnd.day);

    return !todayDate.isBefore(startDate) && !todayDate.isAfter(endDate);
  }

  Future<void> _chooseAddress() async {
    final address = await Navigator.push<Address>(
      context,
      MaterialPageRoute(builder: (_) => const AddressSelectionPage()),
    );

    if (address != null && mounted) {
      setState(() => _selectedAddress = address);
    }
  }

  Future<void> _openOutletGoogleMaps(String link) async {
    final uri = Uri.tryParse(link);

    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link Google Maps tidak valid.')),
      );
      return;
    }

    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka Google Maps.')),
      );
    }
  }

  Future<void> _refreshOutlets() async {
    setState(() => _outletsFuture = OutletService.getOutlets());
    await _outletsFuture;
  }

  bool get _canSubmit {
    if (_isSubmitting || _checkoutItems.isEmpty) return false;
    if (_fulfillmentMethod == _delivery) return _selectedAddress != null;
    return _selectedOutlet != null;
  }

  Future<void> _submitOrder() async {
    if (!_canSubmit || _isSubmitting) return;

    final items = _checkoutItems;
    if (_orderType == _preOrder && !await _preOrderEligibilityFuture) {
      _showMessage(
        'Pre-order hanya tersedia untuk akun Toko/Horeca terverifikasi dan varian dengan periode pre-order aktif.',
      );
      return;
    }
    if (items.length > 50) {
      _showMessage('Maksimal 50 baris item dalam satu pesanan.');
      return;
    }

    // API Laravel mensyaratkan id_varian yang berbeda pada setiap baris.
    final variantIds = items.map((item) => item.variant.idVarian).toSet();
    if (variantIds.length != items.length) {
      _showMessage(
        'Varian yang sama tidak dapat dikirim dalam dua jenis harga pada satu pesanan. '
        'Silakan sisakan satu jenis harga untuk setiap varian.',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final order = await OrderService.createOrder(
        jenisPemenuhan: _orderType,
        jenisPesanan: _fulfillmentMethod,
        idAlamat: _fulfillmentMethod == _delivery
            ? _selectedAddress!.idAlamat
            : null,
        idOutlet: _fulfillmentMethod == _pickup
            ? _selectedOutlet!.idOutlet
            : null,
        catatan: _noteController.text,
        items: items,
      );

      // Pesanan sudah tercatat. Kosongkan keranjang sebelum membuat transaksi
      // pembayaran agar kegagalan gateway tidak menyebabkan pesanan dibuat ulang.
      if (widget.clearCartOnSuccess) CartService.clear();

      if (!mounted) return;

      Map<String, dynamic>? payment;
      String? paymentError;
      final rawOrderId = order['id_pesanan'];
      final orderId = rawOrderId is int
          ? rawOrderId
          : int.tryParse(rawOrderId?.toString() ?? '');

      if (orderId == null || orderId <= 0) {
        paymentError =
            'Pesanan berhasil dibuat, tetapi ID pesanan tidak tersedia untuk memulai pembayaran. '
            'Jangan membuat pesanan baru. Periksa riwayat pesanan.';
      } else {
        try {
          payment = await PaymentService.createPayment(
            idPesanan: orderId,
            jenisPembayaran: _paymentType,
          );
        } on PaymentApiException catch (error) {
          paymentError = error.message;
        } catch (_) {
          paymentError =
              'Pesanan berhasil dibuat, tetapi status pembuatan pembayaran belum dapat dipastikan. '
              'Periksa detail pesanan sebelum mencoba kembali.';
        }
      }

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderSuccessPage(
            order: order,
            payment: payment,
            paymentError: paymentError,
          ),
        ),
      );
    } on OrderApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Respons server tidak dapat dipastikan. Periksa riwayat pesanan '
          'sebelum mengirim ulang agar tidak membuat pesanan ganda. ($error)',
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _rupiah(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      final remaining = digits.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) buffer.write('.');
    }
    return 'Rp $buffer';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final items = _checkoutItems;
    final total = items.fold<int>(
      0,
      (sum, item) => sum + item.subtotalSetelahDiskon,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('Keranjang masih kosong.'))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      _buildOrderTypeCard(),
                      const SizedBox(height: 14),
                      _buildFulfillmentMethodCard(),
                      const SizedBox(height: 14),
                      _buildPaymentSelectionCard(),
                      const SizedBox(height: 14),
                      if (_fulfillmentMethod == _delivery)
                        _buildDeliveryAddressCard()
                      else
                        _buildOutletSelectionCard(),
                      const SizedBox(height: 14),
                      _buildOrderSummary(items),
                      const SizedBox(height: 14),
                      _buildNoteField(),
                      if (_fulfillmentMethod == _delivery) ...[
                        const SizedBox(height: 14),
                        _buildShippingInformation(),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
          ),
        ],
      ),
      bottomNavigationBar: items.isEmpty
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 12,
                    offset: Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total (estimasi)',
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          _rupiah(total),
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _canSubmit ? _submitOrder : null,
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Buat Pesanan Sekarang'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // Kepala halaman: putih bersih, tombol kembali di kiri, judul di tengah.
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 60,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 8,
                child: IconButton(
                  tooltip: 'Kembali',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Text(
                'Checkout',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Judul kartu: ikon di kotak peach + teks tebal.
  Widget _cardTitle(IconData icon, String title) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.secondarySoft,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 20, color: AppColors.secondary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  // Pilihan radio berbingkai; yang terpilih berlatar merah muda.
  Widget _optionTile<T>({
    required T value,
    required T? groupValue,
    required String title,
    String? subtitle,
  }) {
    final selected = value == groupValue;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RadioListTile<T>(
        value: value,
        activeColor: AppColors.primary,
        selected: selected,
        selectedTileColor: AppColors.primarySoft,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: subtitle == null ? null : Text(subtitle),
      ),
    );
  }

  Widget _buildOrderTypeCard() {
    final isPreOrder = _orderType == _preOrder;
    return _CheckoutCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle(Icons.assignment_outlined, 'Jenis Pesanan'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: isPreOrder
                    ? AppColors.accentSoft
                    : AppColors.secondarySoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isPreOrder
                        ? Icons.event_available
                        : Icons.inventory_2_outlined,
                    size: 18,
                    color: isPreOrder
                        ? const Color(0xFFC98A00)
                        : AppColors.secondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isPreOrder ? 'Pre-order' : 'Reguler',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isPreOrder
                  ? 'Pesanan ini masuk ke pencatatan kebutuhan produksi dan tidak mengurangi stok reguler.'
                  : 'Pesanan ini menggunakan stok reguler yang tersedia saat checkout.',
              style: AppTextStyles.bodySmall,
            ),
            if (isPreOrder)
              FutureBuilder<bool>(
                future: _preOrderEligibilityFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: LinearProgressIndicator(),
                    );
                  }
                  if (snapshot.data != true) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Akun atau periode pre-order belum memenuhi persyaratan. Pesanan tidak dapat dilanjutkan.',
                        style: TextStyle(color: AppColors.error),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFulfillmentMethodCard() {
    return _CheckoutCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: RadioGroup<String>(
          groupValue: _fulfillmentMethod,
          onChanged: (value) {
            if (value != null) setState(() => _fulfillmentMethod = value);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle(
                Icons.local_shipping_outlined,
                'Metode Pemenuhan Pesanan',
              ),
              const SizedBox(height: 12),
              _optionTile<String>(
                value: _delivery,
                groupValue: _fulfillmentMethod,
                title: 'Pengiriman',
                subtitle: 'Pesanan dikirim ke alamat pelanggan.',
              ),
              _optionTile<String>(
                value: _pickup,
                groupValue: _fulfillmentMethod,
                title: 'Ambil di Outlet',
                subtitle: 'Pelanggan mengambil pesanan langsung di outlet.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentSelectionCard() {
    return _CheckoutCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle(Icons.payments_outlined, 'Pembayaran'),
            const SizedBox(height: 10),
            const Text(
              'Pembayaran digital diproses melalui Midtrans. Nominal final '
              'ditentukan dan divalidasi oleh Laravel.',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 12),
            RadioGroup<String>(
              groupValue: _paymentType,
              onChanged: (value) {
                if (value != null) setState(() => _paymentType = value);
              },
              child: Column(
                children: [
                  _optionTile<String>(
                    value: 'penuh',
                    groupValue: _paymentType,
                    title: 'Bayar penuh',
                    subtitle: 'Membayar seluruh tagihan produk.',
                  ),
                ],
              ),
            ),
            FutureBuilder<bool>(
              future: _dpEligibilityFuture,
              builder: (context, snapshot) {
                if (snapshot.data != true) {
                  if (_paymentType == 'dp') {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && _paymentType == 'dp') {
                        setState(() => _paymentType = 'penuh');
                      }
                    });
                  }
                  return const SizedBox.shrink();
                }

                return RadioGroup<String>(
                  groupValue: _paymentType,
                  onChanged: (value) {
                    if (value != null) setState(() => _paymentType = value);
                  },
                  child: _optionTile<String>(
                    value: 'dp',
                    groupValue: _paymentType,
                    title: 'DP 50%',
                    subtitle:
                        'Khusus Toko/Horeca terverifikasi. '
                        'Tetap bergantung pada minimum nominal dan pengaturan DP mitra.',
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            const Text(
              'DP dapat dipilih untuk pesanan reguler maupun pre-order. '
              'Jika tidak memenuhi ketentuan, Laravel akan meminta pembayaran penuh.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            if (_fulfillmentMethod == _pickup)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Pembayaran tunai di outlet belum tersedia melalui endpoint aplikasi saat ini. '
                  'Untuk checkout tahap ini, gunakan Midtrans.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryAddressCard() {
    final address = _selectedAddress;
    return _CheckoutCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _cardTitle(
                    Icons.location_on_outlined,
                    'Alamat Pengiriman',
                  ),
                ),
                TextButton(
                  onPressed: _chooseAddress,
                  child: Text(address == null ? 'Pilih Alamat' : 'Ubah'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (address == null)
              const Text('Alamat wajib dipilih untuk metode pengiriman.')
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${address.namaPenerima} • ${address.nomorTelepon}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${address.label}: ${address.alamatLengkap}, ${address.kota}, '
                      '${address.provinsi} ${address.kodePos}',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutletSelectionCard() {
    return _CheckoutCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<List<Outlet>>(
          future: _outletsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Daftar outlet gagal dimuat.'),
                  TextButton(
                    onPressed: _refreshOutlets,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              );
            }

            final outlets = snapshot.data ?? [];
            if (outlets.isEmpty) {
              return const Text(
                'Belum ada outlet yang tersedia untuk pengambilan.',
              );
            }

            if (_selectedOutlet == null ||
                !outlets.any(
                  (outlet) => outlet.idOutlet == _selectedOutlet!.idOutlet,
                )) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _selectedOutlet == null) {
                  setState(() => _selectedOutlet = outlets.first);
                }
              });
            }

            return RadioGroup<int>(
              groupValue: _selectedOutlet?.idOutlet,
              onChanged: (value) {
                if (value == null) return;
                final selected = outlets.where(
                  (item) => item.idOutlet == value,
                );
                if (selected.isNotEmpty) {
                  setState(() => _selectedOutlet = selected.first);
                }
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _cardTitle(
                    Icons.storefront_outlined,
                    'Pilih Outlet Pengambilan',
                  ),
                  const SizedBox(height: 12),
                  ...outlets.map(
                    (outlet) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _optionTile<int>(
                          value: outlet.idOutlet,
                          groupValue: _selectedOutlet?.idOutlet,
                          title: outlet.namaOutlet,
                          subtitle: outlet.alamat,
                        ),
                        if (outlet.linkGoogleMaps != null &&
                            outlet.linkGoogleMaps!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 8),
                            child: TextButton.icon(
                              onPressed: () => _openOutletGoogleMaps(
                                outlet.linkGoogleMaps!,
                              ),
                              icon: const Icon(Icons.directions_outlined),
                              label: const Text('Lihat lokasi di Google Maps'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrderSummary(List<CartItem> items) {
    final subtotal = items.fold<int>(
      0,
      (total, item) => total + item.subtotalSetelahDiskon,
    );
    final totalDiskon = items.fold<int>(
      0,
      (total, item) => total + item.diskonItem,
    );

    return _CheckoutCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle(Icons.receipt_long_outlined, 'Ringkasan Pesanan'),
            const SizedBox(height: 14),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.product.namaProduk,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.variant.namaVarian} • ${item.quantity} x '
                            '${_rupiah(item.price.harga)}',
                            softWrap: true,
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (item.diskonItem > 0)
                            Text(
                              _rupiah(item.subtotal),
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          Text(
                            _rupiah(item.subtotalSetelahDiskon),
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                            softWrap: true,
                          ),
                          if (item.diskonItem > 0)
                            Text(
                              'Diskon ${item.variant.campaignAktif!.nilaiPersen}%',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.success,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(color: AppColors.border),
            const SizedBox(height: 4),
            if (totalDiskon > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total diskon Campaign'),
                  Text(
                    '-${_rupiah(totalDiskon)}',
                    style: const TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Subtotal setelah diskon (estimasi)',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _rupiah(subtotal),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Nominal final dihitung ulang oleh Laravel saat pesanan dibuat.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteField() {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );

    return _CheckoutCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _noteController,
          maxLines: 3,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: 'Catatan pesanan (opsional)',
            hintText: 'Tambahkan catatan untuk pesanan...',
            alignLabelWithHint: true,
            filled: true,
            fillColor: AppColors.background,
            border: border(AppColors.border, 1),
            enabledBorder: border(AppColors.border, 1),
            focusedBorder: border(AppColors.primary, 1.6),
          ),
        ),
      ),
    );
  }

  Widget _buildShippingInformation() {
    return _CheckoutCard(
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, color: AppColors.secondary),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Biaya pengiriman dibayarkan penerima kepada kurir saat pesanan diterima. '
                'Biaya pengiriman tidak termasuk subtotal produk TWFOOD.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Kartu putih membulat dengan garis tipis dan bayangan lembut.
class _CheckoutCard extends StatelessWidget {
  final Widget child;

  const _CheckoutCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: child,
    );
  }
}