import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import '../widgets/auth_modal.dart';

class AnalyticsTab extends StatefulWidget {
  final SumutGoState appState;

  const AnalyticsTab({super.key, required this.appState});

  @override
  State<AnalyticsTab> createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends State<AnalyticsTab> {
  // Wisata (JejakSumut)
  bool _wisataLoading = false;
  bool _wisataLoaded = false;
  String? _wisataError;
  List<Map<String, dynamic>> _wisataItems = [];
  int _wisataPage = 1;
  int _wisataTotalPages = 1;
  int _wisataTotalData = 0;
  List<Map<String, dynamic>> _wisataCategories = [];
  List<Map<String, dynamic>> _wisataCities = [];
  bool _wisataFiltersLoaded = false;
  final _wisataSearchCtrl = TextEditingController();
  String _wisataKategori = '';
  String _wisataKota = '';

  // Kuliner
  bool _kulinerLoading = false;
  bool _kulinerLoaded = false;
  String? _kulinerError;
  String _kulinerBaseUrl = 'https://irk-charting-shrank.ngrok-free.dev';
  List<Map<String, dynamic>> _kulinerItems = [];
  int _kulinerPage = 1;
  int _kulinerTotalPages = 1;
  int _kulinerTotalData = 0;
  List<Map<String, dynamic>> _kulinerCategories = [];
  bool _kulinerCatLoaded = false;
  final _kulinerSearchCtrl = TextEditingController();
  String _kulinerKategori = '';

  // Hotel
  bool _hotelLoading = false;
  bool _hotelLoaded = false;
  String? _hotelError;
  List<Map<String, dynamic>> _hotelItems = [];
  int _hotelPage = 1;
  int _hotelTotalPages = 1;
  int _hotelTotalData = 0;
  List<Map<String, dynamic>> _hotelKecamatanList = [];
  bool _hotelKecLoaded = false;
  final _hotelSearchCtrl = TextEditingController();
  String _hotelKecamatan = '';
  String _hotelSarapan = '';
  String _hotelRatingMin = '';

  // Transportasi
  bool _transLoading = false;
  bool _transLoaded = false;
  String? _transError;
  List<Map<String, dynamic>> _transProviders = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadActiveTabData());
  }

  @override
  void didUpdateWidget(covariant AnalyticsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadActiveTabData();
  }

  @override
  void dispose() {
    _wisataSearchCtrl.dispose();
    _kulinerSearchCtrl.dispose();
    _hotelSearchCtrl.dispose();
    super.dispose();
  }

  void _loadActiveTabData() {
    final tab = widget.appState.ecoTab;
    if (tab == 'destinations' && !_wisataLoaded && !_wisataLoading && _wisataError == null) {
      _loadWisataFilters();
      _fetchWisata(1);
    } else if (tab == 'culinaries' && widget.appState.isAuthenticated && !_kulinerLoaded && !_kulinerLoading && _kulinerError == null) {
      _loadKulinerKategori();
      _fetchKuliner(1);
    } else if (tab == 'hotels' && widget.appState.isAuthenticated && !_hotelLoaded && !_hotelLoading && _hotelError == null) {
      _loadHotelKecamatan();
      _fetchHotels(1);
    } else if (tab == 'transports' && widget.appState.isAuthenticated && !_transLoaded && !_transLoading && _transError == null) {
      _fetchTransportProviders();
    }
  }

  Future<void> _loadWisataFilters() async {
    if (_wisataFiltersLoaded) return;
    try {
      final results = await Future.wait([
        widget.appState.api.getJejakSumutKategori(),
        widget.appState.api.getJejakSumutKabupatenKota(),
      ]);
      if (!mounted) return;
      setState(() {
        _wisataCategories = extractApiList(results[0]['data']);
        _wisataCities = extractApiList(results[1]['data']);
        _wisataFiltersLoaded = true;
      });
    } catch (_) {}
  }

  Future<void> _fetchWisata(int page) async {
    setState(() {
      _wisataLoading = true;
      _wisataError = null;
      _wisataPage = page;
    });
    try {
      final resp = await widget.appState.api.getJejakSumutDestinasi(
        batas: 12,
        halaman: page,
        kataKunci: _wisataSearchCtrl.text.trim(),
        kategori: _wisataKategori,
        kota: _wisataKota,
      );
      final list = extractApiList(resp['data']);
      final pag = resp['paginasi'] is Map ? Map<String, dynamic>.from(resp['paginasi'] as Map) : {};
      if (!mounted) return;
      setState(() {
        _wisataItems = list;
        _wisataTotalData = int.tryParse('${pag['total_data'] ?? list.length}') ?? list.length;
        _wisataTotalPages = (int.tryParse('${pag['total_halaman'] ?? 1}') ?? 1).clamp(1, 999);
        _wisataLoaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _wisataError = 'Gagal memuat destinasi JejakSumut.');
    } finally {
      if (mounted) setState(() => _wisataLoading = false);
    }
  }

  Future<void> _loadKulinerKategori() async {
    if (_kulinerCatLoaded || !widget.appState.isAuthenticated) return;
    try {
      final resp = await widget.appState.api.getKulinerKategori();
      if (!mounted) return;
      setState(() {
        _kulinerCategories = extractApiList(resp['data']);
        _kulinerCatLoaded = true;
      });
    } catch (_) {}
  }

  Future<void> _fetchKuliner(int page) async {
    if (!widget.appState.isAuthenticated) return;
    setState(() {
      _kulinerLoading = true;
      _kulinerError = null;
      _kulinerPage = page;
    });
    try {
      final resp = await widget.appState.api.getKulinerRestoran({
        'page': page.toString(),
        'per_page': '12',
        if (_kulinerSearchCtrl.text.trim().isNotEmpty) 'q': _kulinerSearchCtrl.text.trim(),
        if (_kulinerKategori.isNotEmpty) 'kategori': _kulinerKategori,
      });
      final list = extractApiList(resp['data']);
      final meta = resp['meta'] is Map ? Map<String, dynamic>.from(resp['meta'] as Map) : {};
      if (!mounted) return;
      setState(() {
        if ((meta['base_url'] ?? '').toString().isNotEmpty) {
          _kulinerBaseUrl = meta['base_url'].toString();
        }
        _kulinerItems = list;
        _kulinerTotalData = int.tryParse('${meta['total'] ?? list.length}') ?? list.length;
        _kulinerTotalPages = (int.tryParse('${meta['total_pages'] ?? 1}') ?? 1).clamp(1, 999);
        _kulinerLoaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _kulinerError = e.toString());
    } finally {
      if (mounted) setState(() => _kulinerLoading = false);
    }
  }

  Future<void> _loadHotelKecamatan() async {
    if (_hotelKecLoaded || !widget.appState.isAuthenticated) return;
    try {
      final resp = await widget.appState.api.getHotelKecamatan();
      if (!mounted) return;
      setState(() {
        _hotelKecamatanList = extractApiList(resp['data']);
        _hotelKecLoaded = true;
      });
    } catch (_) {}
  }

  Future<void> _fetchHotels(int page) async {
    if (!widget.appState.isAuthenticated) return;
    setState(() {
      _hotelLoading = true;
      _hotelError = null;
      _hotelPage = page;
    });
    try {
      final resp = await widget.appState.api.getHotels({
        'page': page.toString(),
        'limit': '12',
        if (_hotelSearchCtrl.text.trim().isNotEmpty) 'q': _hotelSearchCtrl.text.trim(),
        if (_hotelKecamatan.isNotEmpty) 'kecamatan': _hotelKecamatan,
        if (_hotelSarapan.isNotEmpty) 'sarapan': _hotelSarapan,
        if (_hotelRatingMin.isNotEmpty) 'rating_min': _hotelRatingMin,
      });
      final list = extractApiList(resp['data']);
      final meta = resp['meta'] is Map ? Map<String, dynamic>.from(resp['meta'] as Map) : {};
      if (!mounted) return;
      setState(() {
        _hotelItems = list;
        _hotelTotalData = int.tryParse('${meta['total'] ?? list.length}') ?? list.length;
        _hotelTotalPages = (int.tryParse('${meta['total_pages'] ?? 1}') ?? 1).clamp(1, 999);
        _hotelLoaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _hotelError = e.toString());
    } finally {
      if (mounted) setState(() => _hotelLoading = false);
    }
  }

  Future<void> _fetchTransportProviders() async {
    if (!widget.appState.isAuthenticated) return;
    setState(() {
      _transLoading = true;
      _transError = null;
    });
    try {
      final resp = await widget.appState.api.getTransportMaster('penyedia');
      if (!mounted) return;
      setState(() {
        _transProviders = extractApiList(resp['data'], ['penyedia', 'providers', 'data']);
        _transLoaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _transError = e.toString());
    } finally {
      if (mounted) setState(() => _transLoading = false);
    }
  }

  String _resolveKulinerPhoto(dynamic rawFoto) {
    final f = (rawFoto ?? '').toString().trim();
    if (f.isEmpty) return '';
    if (f.startsWith('http://') || f.startsWith('https://')) return f;
    return '${_kulinerBaseUrl.replaceAll(RegExp(r'/$'), '')}/${f.replaceAll(RegExp(r'^/'), '')}';
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    final ecoTab = appState.ecoTab;
    final isWide = MediaQuery.of(context).size.width >= 900;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 28 : 14, vertical: 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: SumutColors.lokaleBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 12,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Direktori Destinasi & Mitra Perjalanan',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: SumutColors.ink),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pilih destinasi, kuliner, hotel, atau penyedia transportasi untuk melihat detail layanan.',
                          style: TextStyle(fontSize: 12, color: SumutColors.muted),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: SumutColors.lokaleSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: SumutColors.lokaleBorder),
                      ),
                      child: Wrap(
                        spacing: 4,
                        children: [
                          _EcoTabPill(
                            'Wisata (${_wisataTotalData > 0 ? _wisataTotalData : appState.master.destinations.length})',
                            'destinations',
                            ecoTab == 'destinations',
                            (t) {
                              appState.setEcoTab(t);
                              _loadActiveTabData();
                            },
                          ),
                          _EcoTabPill(
                            'Kuliner (${_kulinerTotalData > 0 ? _kulinerTotalData : appState.master.culinaries.length})',
                            'culinaries',
                            ecoTab == 'culinaries',
                            (t) {
                              appState.setEcoTab(t);
                              _loadActiveTabData();
                            },
                          ),
                          _EcoTabPill(
                            'Hotel (${_hotelTotalData > 0 ? _hotelTotalData : appState.master.hotels.length})',
                            'hotels',
                            ecoTab == 'hotels',
                            (t) {
                              appState.setEcoTab(t);
                              _loadActiveTabData();
                            },
                          ),
                          _EcoTabPill(
                            'Transportasi (${_transProviders.isNotEmpty ? _transProviders.length : appState.master.transports.length})',
                            'transports',
                            ecoTab == 'transports',
                            (t) {
                              appState.setEcoTab(t);
                              _loadActiveTabData();
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24, color: Color(0xFFF1F5F9)),
                if (ecoTab == 'destinations') _buildWisataSection(context),
                if (ecoTab == 'culinaries') _buildKulinerSection(context),
                if (ecoTab == 'hotels') _buildHotelSection(context),
                if (ecoTab == 'transports') _buildTransportSection(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginPrompt(String label) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        children: [
          Text(
            'Silakan masuk terlebih dahulu untuk mengakses $label.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: SumutColors.ink),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () async {
              final ok = await showAuthModal(context, widget.appState, initialMode: 'login');
              if (ok && mounted) _loadActiveTabData();
            },
            child: const Text('Masuk Akun'),
          ),
        ],
      ),
    );
  }

  Widget _buildPagination(int page, int totalPages, String infoText, ValueChanged<int> onPage) {
    if (totalPages <= 1 && page <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(infoText, style: const TextStyle(fontSize: 11.5, color: SumutColors.muted)),
          ),
          Row(
            children: [
              OutlinedButton(
                onPressed: page > 1 ? () => onPage(page - 1) : null,
                style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                child: const Text('Sebelumnya', style: TextStyle(fontSize: 11)),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: page < totalPages ? () => onPage(page + 1) : null,
                style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                child: const Text('Berikutnya', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWisataSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SumutColors.lokaleSoft.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SumutColors.lokaleBorder),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                child: TextField(
                  controller: _wisataSearchCtrl,
                  decoration: const InputDecoration(hintText: 'Cari wisata (mis. Danau Toba)...', isDense: true),
                  style: const TextStyle(fontSize: 12),
                  onSubmitted: (_) => _fetchWisata(1),
                ),
              ),
              if (_wisataCategories.isNotEmpty)
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<String>(
                    initialValue: _wisataKategori,
                    isDense: true,
                    isExpanded: true,
                    decoration: const InputDecoration(isDense: true),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Semua Kategori', style: TextStyle(fontSize: 12))),
                      ..._wisataCategories.map((c) {
                        final val = (c['slug'] ?? c['nama'] ?? '').toString();
                        return DropdownMenuItem(
                          value: val,
                          child: Text('${c['nama'] ?? val}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                        );
                      }),
                    ],
                    onChanged: (v) {
                      setState(() => _wisataKategori = v ?? '');
                      _fetchWisata(1);
                    },
                  ),
                ),
              if (_wisataCities.isNotEmpty)
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<String>(
                    initialValue: _wisataKota,
                    isDense: true,
                    isExpanded: true,
                    decoration: const InputDecoration(isDense: true),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Semua Kab/Kota', style: TextStyle(fontSize: 12))),
                      ..._wisataCities.map((ct) {
                        final raw = (ct['nama'] ?? ct['nama_kabupaten_kota'] ?? '').toString().trim();
                        final clean = raw.replaceFirst(RegExp(r'^(Kabupaten|Kota)\s+', caseSensitive: false), '');
                        return DropdownMenuItem(
                          value: clean,
                          child: Text(raw, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                        );
                      }),
                    ],
                    onChanged: (v) {
                      setState(() => _wisataKota = v ?? '');
                      _fetchWisata(1);
                    },
                  ),
                ),
              ElevatedButton(onPressed: () => _fetchWisata(1), child: const Text('Cari', style: TextStyle(fontSize: 12))),
              OutlinedButton(
                onPressed: () {
                  _wisataSearchCtrl.clear();
                  setState(() {
                    _wisataKategori = '';
                    _wisataKota = '';
                  });
                  _fetchWisata(1);
                },
                style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                child: const Text('Reset', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_wisataLoading)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: SumutColors.lokale)))
        else if (_wisataError != null && _wisataItems.isEmpty)
          Column(
            children: [
              Text(_wisataError!, style: const TextStyle(fontSize: 12, color: SumutColors.amberText)),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => _fetchWisata(_wisataPage), child: const Text('Coba Lagi')),
            ],
          )
        else
          _buildGrid(
            context,
            _wisataItems.length,
            (i) {
              final w = _wisataItems[i];
              final nama = (w['nama'] ?? '-').toString();
              final kat = (w['kategori'] ?? 'Wisata').toString();
              final kota = (w['nama_kabupaten_kota'] ?? w['kota'] ?? 'Sumatera Utara').toString();
              final foto = (w['foto_url'] ?? w['foto_utama'] ?? '').toString();
              final tiket = (w['label_harga_tiket'] ?? '').toString();
              return _PartnerCard(
                badge: kat,
                title: nama,
                subtitle: '$kota${tiket.isNotEmpty ? ' • $tiket' : ''}',
                imageUrl: foto,
                buttonLabel: 'Lihat Detail & Pemandu',
                onTap: () => _showWisataDetail(w),
              );
            },
          ),
        _buildPagination(
          _wisataPage,
          _wisataTotalPages,
          'Halaman $_wisataPage dari $_wisataTotalPages ($_wisataTotalData destinasi)',
          _fetchWisata,
        ),
      ],
    );
  }

  Widget _buildKulinerSection(BuildContext context) {
    if (!widget.appState.isAuthenticated) return _buildLoginPrompt('daftar kuliner Kuliner Khas Medan API');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SumutColors.lokaleSoft.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SumutColors.lokaleBorder),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                child: TextField(
                  controller: _kulinerSearchCtrl,
                  decoration: const InputDecoration(hintText: 'Cari kuliner (mis. Soto, Durian)...', isDense: true),
                  style: const TextStyle(fontSize: 12),
                  onSubmitted: (_) => _fetchKuliner(1),
                ),
              ),
              if (_kulinerCategories.isNotEmpty)
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<String>(
                    initialValue: _kulinerKategori,
                    isDense: true,
                    isExpanded: true,
                    decoration: const InputDecoration(isDense: true),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Semua Kategori Kuliner', style: TextStyle(fontSize: 12))),
                      ..._kulinerCategories.map((c) {
                        final name = (c['nama'] ?? '').toString().trim();
                        return DropdownMenuItem(value: name, child: Text(name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)));
                      }),
                    ],
                    onChanged: (v) {
                      setState(() => _kulinerKategori = v ?? '');
                      _fetchKuliner(1);
                    },
                  ),
                ),
              ElevatedButton(onPressed: () => _fetchKuliner(1), child: const Text('Cari', style: TextStyle(fontSize: 12))),
              OutlinedButton(
                onPressed: () {
                  _kulinerSearchCtrl.clear();
                  setState(() => _kulinerKategori = '');
                  _fetchKuliner(1);
                },
                style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                child: const Text('Reset', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_kulinerLoading)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: SumutColors.lokale)))
        else if (_kulinerError != null && _kulinerItems.isEmpty)
          Column(
            children: [
              Text(_kulinerError!, style: const TextStyle(fontSize: 12, color: SumutColors.amberText)),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => _fetchKuliner(_kulinerPage), child: const Text('Coba Lagi')),
            ],
          )
        else
          _buildGrid(
            context,
            _kulinerItems.length,
            (i) {
              final k = _kulinerItems[i];
              final nama = (k['nama'] ?? '-').toString();
              final kat = (k['kategori'] ?? 'Kuliner').toString();
              final kec = (k['kecamatan'] ?? 'Medan').toString();
              final rating = double.tryParse('${k['rating'] ?? 0}') ?? 0;
              final foto = _resolveKulinerPhoto(k['foto']);
              return _PartnerCard(
                badge: kat,
                badgeRight: rating > 0 ? '★ ${rating.toStringAsFixed(1)}' : null,
                title: nama,
                subtitle: '$kec${k['info_halal'] != null ? ' • ${k['info_halal']}' : ''}',
                imageUrl: foto,
                buttonLabel: 'Lihat Detail & Menu',
                onTap: () => _showKulinerDetail(k),
              );
            },
          ),
        _buildPagination(
          _kulinerPage,
          _kulinerTotalPages,
          'Halaman $_kulinerPage dari $_kulinerTotalPages ($_kulinerTotalData restoran)',
          _fetchKuliner,
        ),
      ],
    );
  }

  Widget _buildHotelSection(BuildContext context) {
    if (!widget.appState.isAuthenticated) return _buildLoginPrompt('daftar hotel Singgah Medan API');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SumutColors.lokaleSoft.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SumutColors.lokaleBorder),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 210,
                child: TextField(
                  controller: _hotelSearchCtrl,
                  decoration: const InputDecoration(hintText: 'Cari nama hotel...', isDense: true),
                  style: const TextStyle(fontSize: 12),
                  onSubmitted: (_) => _fetchHotels(1),
                ),
              ),
              if (_hotelKecamatanList.isNotEmpty)
                SizedBox(
                  width: 170,
                  child: DropdownButtonFormField<String>(
                    initialValue: _hotelKecamatan,
                    isDense: true,
                    isExpanded: true,
                    decoration: const InputDecoration(isDense: true),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Semua Kecamatan', style: TextStyle(fontSize: 12))),
                      ..._hotelKecamatanList.map((k) {
                        final name = (k['kecamatan'] ?? k['nama'] ?? '').toString().trim();
                        return DropdownMenuItem(value: name, child: Text(name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)));
                      }),
                    ],
                    onChanged: (v) {
                      setState(() => _hotelKecamatan = v ?? '');
                      _fetchHotels(1);
                    },
                  ),
                ),
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<String>(
                  initialValue: _hotelSarapan,
                  isDense: true,
                  decoration: const InputDecoration(isDense: true),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Sarapan: Semua', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem(value: 'ya', child: Text('Termasuk Sarapan', style: TextStyle(fontSize: 12))),
                  ],
                  onChanged: (v) {
                    setState(() => _hotelSarapan = v ?? '');
                    _fetchHotels(1);
                  },
                ),
              ),
              SizedBox(
                width: 140,
                child: DropdownButtonFormField<String>(
                  initialValue: _hotelRatingMin,
                  isDense: true,
                  decoration: const InputDecoration(isDense: true),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Rating: Semua', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem(value: '4', child: Text('4.0★+', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem(value: '4.5', child: Text('4.5★+', style: TextStyle(fontSize: 12))),
                  ],
                  onChanged: (v) {
                    setState(() => _hotelRatingMin = v ?? '');
                    _fetchHotels(1);
                  },
                ),
              ),
              ElevatedButton(onPressed: () => _fetchHotels(1), child: const Text('Cari', style: TextStyle(fontSize: 12))),
              OutlinedButton(
                onPressed: () {
                  _hotelSearchCtrl.clear();
                  setState(() {
                    _hotelKecamatan = '';
                    _hotelSarapan = '';
                    _hotelRatingMin = '';
                  });
                  _fetchHotels(1);
                },
                style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                child: const Text('Reset', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_hotelLoading)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: SumutColors.lokale)))
        else if (_hotelError != null && _hotelItems.isEmpty)
          Column(
            children: [
              Text(_hotelError!, style: const TextStyle(fontSize: 12, color: SumutColors.amberText)),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => _fetchHotels(_hotelPage), child: const Text('Coba Lagi')),
            ],
          )
        else
          _buildGrid(
            context,
            _hotelItems.length,
            (i) {
              final h = _hotelItems[i];
              final nama = (h['nama'] ?? '-').toString();
              final kec = (h['kecamatan'] ?? h['kota'] ?? 'Medan').toString();
              final rating = double.tryParse('${h['rating'] ?? 0}') ?? 0;
              final sarapan = (h['sarapan'] ?? '').toString().toLowerCase() == 'ya';
              return _PartnerCard(
                badge: kec,
                badgeRight: rating > 0 ? '★ ${rating.toStringAsFixed(1)}' : null,
                title: nama,
                subtitle: '${sarapan ? 'Termasuk Sarapan' : 'Hotel Mitra'}${h['jumlah_ulasan'] != null ? ' • ${h['jumlah_ulasan']} ulasan' : ''}',
                buttonLabel: 'Lihat Detail & Pemandu',
                onTap: () => _showHotelDetail(h),
              );
            },
          ),
        _buildPagination(
          _hotelPage,
          _hotelTotalPages,
          'Halaman $_hotelPage dari $_hotelTotalPages ($_hotelTotalData hotel)',
          _fetchHotels,
        ),
      ],
    );
  }

  Widget _buildTransportSection(BuildContext context) {
    if (!widget.appState.isAuthenticated) return _buildLoginPrompt('daftar penyedia Transport API');
    if (_transLoading) {
      return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: SumutColors.lokale)));
    }
    if (_transError != null && _transProviders.isEmpty) {
      return Column(
        children: [
          Text(_transError!, style: const TextStyle(fontSize: 12, color: SumutColors.amberText)),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: _fetchTransportProviders, child: const Text('Coba Lagi')),
        ],
      );
    }
    return _buildGrid(
      context,
      _transProviders.length,
      (i) {
        final p = _transProviders[i];
        final nama = (p['nama_penyedia'] ?? 'Penyedia Transportasi').toString();
        final jenis = (p['jenis_transport'] ?? 'Transportasi').toString();
        return _PartnerCard(
          badge: jenis,
          badgeRight: '#${p['id'] ?? '-'}',
          title: nama,
          subtitle: 'Operator Resmi Transport API',
          buttonLabel: 'Lihat Rute & Jadwal',
          onTap: () => _showTransportProviderDetail(p),
        );
      },
    );
  }

  Widget _buildGrid(BuildContext context, int count, Widget Function(int) itemBuilder) {
    if (count == 0) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('Tidak ada data yang cocok dengan filter.', style: TextStyle(fontSize: 12.5, color: SumutColors.muted))),
      );
    }
    final width = MediaQuery.of(context).size.width;
    if (width < 600) {
      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => itemBuilder(i),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: width >= 1024 ? 4 : 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.92,
      ),
      itemCount: count,
      itemBuilder: (_, i) => itemBuilder(i),
    );
  }

  void _showWisataDetail(Map<String, dynamic> w) {
    final nama = (w['nama'] ?? 'Destinasi').toString();
    final kota = (w['nama_kabupaten_kota'] ?? w['kota'] ?? 'Sumatera Utara').toString();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text((w['kategori'] ?? 'Wisata').toString().toUpperCase(), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
              const SizedBox(height: 4),
              Text(nama, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SumutColors.ink)),
              Text('$kota • ${w['label_harga_tiket'] ?? 'Info tiket belum tersedia'}', style: const TextStyle(fontSize: 12, color: SumutColors.muted)),
              if ((w['deskripsi'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(w['deskripsi'].toString(), style: const TextStyle(fontSize: 12.5, color: SumutColors.ink, height: 1.5)),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.appState.filterByWisataFavorite(nama, [
                      ...nama.split(RegExp(r'[\s,/()-]+')),
                      ...kota.split(RegExp(r'[\s,/()-]+')),
                    ]);
                  },
                  child: const Text('Cari Pemandu SumutGO untuk Destinasi Ini'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showKulinerDetail(Map<String, dynamic> k) async {
    final slug = (k['slug'] ?? '').toString();
    Map<String, dynamic> detail = k;
    if (slug.isNotEmpty) {
      try {
        final resp = await widget.appState.api.getKulinerDetail(slug);
        if (resp['data'] is Map) detail = Map<String, dynamic>.from(resp['data'] as Map);
      } catch (_) {}
    }
    if (!mounted) return;
    final nama = (detail['nama'] ?? 'Restoran').toString();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text((detail['kategori'] ?? 'Kuliner').toString().toUpperCase(), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
              const SizedBox(height: 4),
              Text(nama, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SumutColors.ink)),
              Text('${detail['kecamatan'] ?? 'Medan'} • ${detail['alamat'] ?? '-'}', style: const TextStyle(fontSize: 12, color: SumutColors.muted)),
              if ((detail['deskripsi'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(detail['deskripsi'].toString(), style: const TextStyle(fontSize: 12.5, color: SumutColors.ink, height: 1.5)),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.appState.filterByQuickSearch(nama);
                  },
                  child: const Text('Cari Pemandu Terkait'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showHotelDetail(Map<String, dynamic> h) async {
    final id = int.tryParse('${h['id'] ?? ''}');
    Map<String, dynamic> detail = h;
    if (id != null) {
      try {
        final resp = await widget.appState.api.getHotelDetail(id);
        if (resp['data'] is Map) detail = Map<String, dynamic>.from(resp['data'] as Map);
      } catch (_) {}
    }
    if (!mounted) return;
    final nama = (detail['nama'] ?? 'Hotel').toString();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text((detail['kecamatan'] ?? 'Medan').toString().toUpperCase(), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
              const SizedBox(height: 4),
              Text(nama, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SumutColors.ink)),
              Text((detail['alamat'] ?? '-').toString(), style: const TextStyle(fontSize: 12, color: SumutColors.muted)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    widget.appState.filterByQuickSearch(detail['kecamatan']?.toString() ?? nama);
                  },
                  child: const Text('Cari Pemandu di Kecamatan Ini'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showTransportProviderDetail(Map<String, dynamic> provider) async {
    final pid = '${provider['id'] ?? ''}';
    final pname = (provider['nama_penyedia'] ?? 'Penyedia').toString();
    List<Map<String, dynamic>> routes = [];
    try {
      final resp = await widget.appState.api.getTransportMaster('jadwal');
      final all = extractApiList(resp['data'], ['jadwal', 'schedules', 'data']);
      routes = all.where((j) => '${j['id_penyedia'] ?? ''}' == pid || (j['nama_penyedia'] ?? '').toString().toLowerCase() == pname.toLowerCase()).toList();
    } catch (_) {}
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text((provider['jenis_transport'] ?? 'Transportasi').toString().toUpperCase(), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
              const SizedBox(height: 4),
              Text(pname, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SumutColors.ink)),
              const Divider(height: 20),
              if (routes.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('Belum ada jadwal rute terdaftar untuk penyedia ini.', style: TextStyle(fontSize: 12, color: SumutColors.muted)),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: routes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = routes[i];
                      final jarak = double.tryParse('${r['jarak_km'] ?? 0}') ?? 0;
                      final tarifPerKm = double.tryParse('${r['tarif_per_km'] ?? 0}') ?? 0;
                      final est = (jarak * tarifPerKm).round();
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: SumutColors.lokaleSoft.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: SumutColors.lokaleBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${r['nama_lokasi_asal'] ?? '-'} → ${r['nama_lokasi_tujuan'] ?? '-'}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: SumutColors.ink)),
                            const SizedBox(height: 4),
                            Text('Jam ${r['start_hours'] ?? '-'} - ${r['ended_hours'] ?? '-'} • ${jarak.toStringAsFixed(1)} km • Est. ${SumutFormatters.formatIdr(est)}', style: const TextStyle(fontSize: 11, color: SumutColors.muted)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  final String badge;
  final String? badgeRight;
  final String title;
  final String subtitle;
  final String? imageUrl;
  final String buttonLabel;
  final VoidCallback onTap;

  const _PartnerCard({
    required this.badge,
    this.badgeRight,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (imageUrl != null && imageUrl!.isNotEmpty)
            SizedBox(
              height: 105,
              child: Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(color: SumutColors.lokaleSoft),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: SumutColors.lokaleBorder),
                        ),
                        child: Text(
                          badge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: SumutColors.lokale),
                        ),
                      ),
                    ),
                    if (badgeRight != null) ...[
                      const SizedBox(width: 6),
                      Text(badgeRight!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: SumutColors.amberText)),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: SumutColors.ink)),
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: SumutColors.muted)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: onTap,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SumutColors.lokale,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: SumutColors.lokaleBorder),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                    child: Text(buttonLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EcoTabPill extends StatelessWidget {
  final String label;
  final String tabKey;
  final bool active;
  final ValueChanged<String> onTap;

  const _EcoTabPill(this.label, this.tabKey, this.active, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onTap(tabKey),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? SumutColors.lokale : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : SumutColors.lokale,
          ),
        ),
      ),
    );
  }
}
