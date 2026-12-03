import 'package:flutter/material.dart';

import '../../widgets/twfood_ui.dart';
import '../../models/mitra_refund.dart';
import '../../services/mitra_refund_service.dart';
import '../../theme/app_colors.dart';

class DetailRefundMitraPage extends StatefulWidget {
  final int idRefund;
  const DetailRefundMitraPage({super.key, required this.idRefund});
  @override
  State<DetailRefundMitraPage> createState() => _DetailRefundMitraPageState();
}

class _DetailRefundMitraPageState extends State<DetailRefundMitraPage> {
  late Future<MitraRefund> _future;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = MitraRefundService.fetchDetail(widget.idRefund);
  }

  String _rupiah(dynamic value) {
    final n = int.tryParse(value?.toString() ?? '') ?? 0;
    return 'Rp ${n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  }

  Widget _line(String label, dynamic value) {
    final displayValue = value?.toString().trim();
    final valueText = displayValue == null || displayValue.isEmpty
        ? '-'
        : displayValue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final labelWidget = Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          );
          final valueWidget = Text(valueText);
          if (constraints.maxWidth < 360) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [labelWidget, const SizedBox(height: 3), valueWidget],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 138, child: labelWidget),
              const Text(': '),
              Expanded(child: valueWidget),
            ],
          );
        },
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => TwfoodSurface(
    radius: 16,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );

  Future<void> _automatic(MitraRefund refund) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Proses Refund Otomatis'),
        content: Text(
          'Ajukan refund ${_rupiah(refund.nominalRefund)} ke Midtrans? Permintaan yang diterima akan tetap menunggu konfirmasi bank.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ajukan Refund'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      final message = await MitraRefundService.submitAutomatic(
        idRefund: refund.idRefund,
      );
      if (!mounted) return;
      setState(_load);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _build(MitraRefund refund) {
    final canProcessAutomatic = [
      'menunggu_diproses',
      'gagal',
      'perlu_diproses_ulang',
    ].contains(refund.statusRefund);
    final payment = refund.data['pembayaran'];
    final approver = refund.data['penyetuju'];
    return RefreshIndicator(
      onRefresh: () async {
        setState(_load);
        await _future;
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _section('Informasi Refund', [
            _line('ID refund', refund.idRefund),
            _line('Nomor retur', refund.nomorRetur),
            _line('Nomor pesanan', refund.nomorPesanan),
            _line('Pelanggan', refund.namaPelanggan),
            _line('Jenis refund', refund.jenisRefund),
            _line('Nominal', _rupiah(refund.nominalRefund)),
            _line('Status', MitraRefund.statusLabel(refund.statusRefund)),
            _line('Alasan', refund.data['alasan']),
            _line('Penyetuju', approver is Map ? approver['nama'] : null),
            _line('Disetujui pada', refund.data['disetujui_pada']),
            _line('Diproses pada', refund.data['diproses_pada']),
            _line('Selesai pada', refund.data['selesai_pada']),
          ]),
          const SizedBox(height: 12),
          _section('Pembayaran Sumber', [
            if (payment is Map) ...[
              _line('ID pembayaran', payment['id_pembayaran']),
              _line('ID transaksi', payment['id_transaksi']),
              _line('Metode', payment['metode_pembayaran']),
              _line('Jumlah pembayaran', _rupiah(payment['jumlah_pembayaran'])),
              _line('Status pembayaran', payment['status_pembayaran']),
            ] else
              const Text('Informasi pembayaran tidak tersedia.'),
          ]),
          const SizedBox(height: 12),
          _section('Riwayat Percobaan Refund', [
            if (refund.riwayatPercobaan.isEmpty)
              const Text('Belum ada percobaan refund.')
            else
              ...refund.riwayatPercobaan.map((attempt) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _line(
                        'Percobaan #${attempt['id_percobaan_refund']}',
                        attempt['status_percobaan'],
                      ),
                      _line('Penyedia', attempt['penyedia_pembayaran']),
                      _line('Nominal', _rupiah(attempt['nominal_refund'])),
                      _line('Referensi', attempt['referensi_gateway']),
                      _line('Catatan', attempt['catatan']),
                      _line('Dimulai', attempt['dimulai_pada']),
                      _line('Selesai', attempt['selesai_pada']),
                      const Divider(),
                    ],
                  ),
                );
              }),
          ]),
          if (canProcessAutomatic &&
              payment is Map &&
              payment['status_pembayaran'] == 'paid' &&
              payment['id_transaksi'] != null) ...[
            const SizedBox(height: 12),
            _section('Refund Otomatis Midtrans', [
              const Text(
                'Aplikasi akan memeriksa status settlement sebelum mengirim permintaan. Refund baru dinyatakan berhasil setelah Midtrans mengirim konfirmasi bank.',
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : () => _automatic(refund),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: const Text('Proses Refund Otomatis'),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail Refund')),
    body: FutureBuilder<MitraRefund>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError)
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(snapshot.error.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => setState(_load),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        return TwfoodPageFrame(child: _build(snapshot.data!));
      },
    ),
  );
}
