import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../models/outlet.dart';
import '../../services/outlet_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

class OutletPage extends StatefulWidget {
  const OutletPage({super.key});

  @override
  State<OutletPage> createState() => _OutletPageState();
}

class _OutletPageState extends State<OutletPage> {
  late Future<List<Outlet>> _outletsFuture;

  @override
  void initState() {
    super.initState();

    _outletsFuture = OutletService.getOutlets();
  }

  Future<void> _refreshOutlets() async {
    setState(() {
      _outletsFuture = OutletService.getOutlets();
    });

    await _outletsFuture;
  }

  Future<void> _openGoogleMaps(String link) async {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          Expanded(child: _buildBody()),
        ],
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
                'Outlet TWFOOD',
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

  Widget _buildBody() {
    return FutureBuilder<List<Outlet>>(
      future: _outletsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(
                      color: AppColors.primarySoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.error_outline_rounded,
                      size: 42,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Gagal mengambil data outlet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _refreshOutlets,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final outlets = snapshot.data ?? [];

        if (outlets.isEmpty) {
          return RefreshIndicator(
            onRefresh: _refreshOutlets,
            child: ListView(
              children: [
                const SizedBox(height: 120),
                Center(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(
                      color: AppColors.secondarySoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      size: 42,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Center(
                  child: Text(
                    'Belum ada outlet yang tersedia.',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _refreshOutlets,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: outlets.length,
            itemBuilder: (context, index) {
              final outlet = outlets[index];

              return _buildOutletCard(outlet);
            },
          ),
        );
      },
    );
  }

  Widget _buildOutletCard(Outlet outlet) {
    final hasCoords = outlet.latitude != null && outlet.longitude != null;
    final todayHours = _todayHours(outlet);
    final isOpen = _isOpenNow(todayHours);
    final hint = _openHint(todayHours);
    final mapsLink = _mapsLinkFor(outlet);

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (outlet.foto != null && outlet.foto!.isNotEmpty)
            _buildOutletImage(outlet),
          if (hasCoords) _buildOutletMap(outlet),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Label + status buka/tutup (seperti di website).
                Row(
                  children: [
                    const Text(
                      'LOKASI KAMI',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w800,
                        color: AppColors.secondary,
                      ),
                    ),
                    const Spacer(),
                    if (isOpen != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isOpen
                              ? const Color(0xFFE5F5EC)
                              : AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: isOpen
                                    ? AppColors.success
                                    : AppColors.error,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isOpen ? 'Buka sekarang' : 'Sedang tutup',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: isOpen
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  outlet.namaOutlet,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),

                if (todayHours != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.secondarySoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hari ini · ${_capitalize(todayHours.hari)}',
                          style: AppTextStyles.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _hoursText(todayHours),
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: todayHours.tutup
                                ? AppColors.error
                                : AppColors.textPrimary,
                          ),
                        ),
                        if (hint != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            hint,
                            style: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                if (outlet.alamat != null && outlet.alamat!.isNotEmpty)
                  _buildInfoRow(
                    Icons.location_on_outlined,
                    'Alamat',
                    outlet.alamat!,
                  ),

                if (outlet.nomorTelepon != null &&
                    outlet.nomorTelepon!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _buildInfoRow(
                    Icons.phone_outlined,
                    'Telepon',
                    outlet.nomorTelepon!,
                  ),
                ],

                if (hasCoords) ...[
                  const SizedBox(height: 14),
                  _buildInfoRow(
                    Icons.map_outlined,
                    'Koordinat',
                    '${outlet.latitude}, ${outlet.longitude}',
                  ),
                ],

                if (outlet.deskripsi != null &&
                    outlet.deskripsi!.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    outlet.deskripsi!,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 15,
                      height: 1.55,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],

                // Tombol aksi: Google Maps.
                if (mapsLink != null) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () => _openGoogleMaps(mapsLink),
                      icon: const Icon(Icons.directions_outlined),
                      label: const Text('Buka di Google Maps'),
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                _sectionTitle('Jam Operasional'),
                const SizedBox(height: 4),
                const Text(
                  'Jadwal buka outlet dalam seminggu.',
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: 12),

                if (outlet.jamOperasional.isEmpty)
                  const Text(
                    'Belum ada informasi jam operasional.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final tileWidth = (constraints.maxWidth - 10) / 2;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: outlet.jamOperasional
                            .map(
                              (jam) => SizedBox(
                                width: tileWidth,
                                child: _buildOperatingHour(jam),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            gradient: AppColors.bannerGradient,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildOutletImage(Outlet outlet) {
    return Container(
      width: double.infinity,
      height: 200,
      color: AppColors.secondarySoft,
      child: outlet.foto != null && outlet.foto!.isNotEmpty
          ? Image.network(
              outlet.foto!,
              fit: BoxFit.cover,
              // Di Chrome (web), foto dari server lain bisa gagal karena CORS.
              webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.image_not_supported_outlined,
                  size: 60,
                  color: AppColors.secondary,
                );
              },
            )
          : const Icon(Icons.store_outlined, size: 60),
    );
  }

  // Peta di bagian atas kartu; diketuk untuk membuka Google Maps.
  Widget _buildOutletMap(Outlet outlet) {
    final point = LatLng(outlet.latitude!, outlet.longitude!);
    return SizedBox(
      height: 240,
      width: double.infinity,
      child: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: point,
              initialZoom: 16,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.none,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.twfood.app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: point,
                    width: 52,
                    height: 52,
                    child: const Icon(
                      Icons.location_pin,
                      color: AppColors.primary,
                      size: 46,
                    ),
                  ),
                ],
              ),
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  final link = outlet.linkGoogleMaps;
                  if (link != null && link.isNotEmpty) {
                    _openGoogleMaps(link);
                  } else {
                    _openGoogleMaps(
                      'https://www.google.com/maps/search/?api=1&query=${outlet.latitude},${outlet.longitude}',
                    );
                  }
                },
              ),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppColors.softShadow,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.open_in_new, size: 15, color: AppColors.primary),
                    SizedBox(width: 5),
                    Text(
                      'Buka Maps',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.secondarySoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 21, color: AppColors.secondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14.5,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Tampilan saja: "08:30:00" -> "08:30".
  String _shortTime(String time) {
    return RegExp(r'^\d{2}:\d{2}:\d{2}$').hasMatch(time)
        ? time.substring(0, 5)
        : time;
  }

  // Tampilan saja: "senin" -> "Senin".
  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  // Waktu sekarang dalam WIB (UTC+7), sama seperti website.
  DateTime _nowWib() => DateTime.now().toUtc().add(const Duration(hours: 7));

  static const _dayNames = [
    'senin',
    'selasa',
    'rabu',
    'kamis',
    'jumat',
    'sabtu',
    'minggu',
  ];

  bool _isToday(String hari) {
    final today = _dayNames[_nowWib().weekday - 1];
    return hari.trim().toLowerCase().replaceAll("'", '') == today;
  }

  OutletOperatingHour? _todayHours(Outlet outlet) {
    for (final jam in outlet.jamOperasional) {
      if (_isToday(jam.hari)) return jam;
    }
    return null;
  }

  String _hhmm(String? time) {
    if (time == null) return '';
    return time.length >= 5 ? time.substring(0, 5) : time;
  }

  // true = buka, false = tutup, null = jam hari ini belum diisi.
  bool? _isOpenNow(OutletOperatingHour? jam) {
    if (jam == null) return null;
    if (jam.tutup) return false;

    final buka = _hhmm(jam.jamBuka);
    final tutup = _hhmm(jam.jamTutup);
    if (buka.isEmpty || tutup.isEmpty) return null;

    final now = _nowWib();
    final sekarang =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return sekarang.compareTo(buka) >= 0 && sekarang.compareTo(tutup) < 0;
  }

  String? _openHint(OutletOperatingHour? jam) {
    final open = _isOpenNow(jam);
    if (jam == null || open == null) return null;

    if (open) return 'Tutup pukul ${_hhmm(jam.jamTutup)}';

    final now = _nowWib();
    final sekarang =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    if (!jam.tutup && sekarang.compareTo(_hhmm(jam.jamBuka)) < 0) {
      return 'Buka pukul ${_hhmm(jam.jamBuka)}';
    }
    return null;
  }

  // Alamat Google Maps: pakai link dari data, atau koordinat/alamat.
  String? _mapsLinkFor(Outlet outlet) {
    final link = outlet.linkGoogleMaps;
    if (link != null && link.isNotEmpty) return link;
    if (outlet.latitude != null && outlet.longitude != null) {
      return 'https://www.google.com/maps/search/?api=1&query=${outlet.latitude},${outlet.longitude}';
    }
    final alamat = outlet.alamat;
    if (alamat != null && alamat.isNotEmpty) {
      return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(alamat)}';
    }
    return null;
  }

  String _hoursText(OutletOperatingHour jam) {
    if (jam.tutup) return 'Tutup';
    if ((jam.jamBuka == null || jam.jamBuka!.isEmpty) &&
        (jam.jamTutup == null || jam.jamTutup!.isEmpty)) {
      return 'Jam belum tersedia';
    }
    final buka = jam.jamBuka?.isNotEmpty == true ? _shortTime(jam.jamBuka!) : '-';
    final tutup =
        jam.jamTutup?.isNotEmpty == true ? _shortTime(jam.jamTutup!) : '-';
    return '$buka – $tutup';
  }

  // Satu kotak per hari (seperti jam-grid di website).
  Widget _buildOperatingHour(OutletOperatingHour jam) {
    final today = _isToday(jam.hari);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: today ? AppColors.secondarySoft : AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: today ? AppColors.secondary : AppColors.border,
          width: today ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _capitalize(jam.hari),
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _hoursText(jam),
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: jam.tutup ? AppColors.error : AppColors.textPrimary,
            ),
          ),
          if (today) ...[
            const SizedBox(height: 4),
            const Text(
              'Hari ini',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.secondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}