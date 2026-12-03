import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import '../widgets/auth_modal.dart';
import '../widgets/blur_gate_box.dart';
import '../widgets/guide_detail_sheet.dart';

class PlannerTab extends StatefulWidget {
  final SumutGoState appState;

  const PlannerTab({super.key, required this.appState});

  @override
  State<PlannerTab> createState() => _PlannerTabState();
}

class _PlannerTabState extends State<PlannerTab> {
  bool _loadingTransport = false;
  bool _transportLoaded = false;
  String? _transportError;
  List<Map<String, dynamic>> _modes = [];
  List<Map<String, dynamic>> _locations = [];

  // Tarif form state
  String _nodeTypeFilter = 'ALL';
  int? _asalId;
  int? _tujuanId;
  final _asalCtrl = TextEditingController();
  final _tujuanCtrl = TextEditingController();
  final _jamCtrl = TextEditingController(text: '08:00');
  bool _loadingTarif = false;
  String? _tarifError;
  Map<String, dynamic>? _tarifData;
  List<Map<String, dynamic>> _tarifItems = [];

  // Rekomendasi Wisata form state
  final _userLatCtrl = TextEditingController(text: '3.5952');
  final _userLngCtrl = TextEditingController(text: '98.6722');
  final _wisataNameCtrl = TextEditingController(text: 'Tjong A Fie Mansion');
  final _wisataLatCtrl = TextEditingController(text: '3.5891');
  final _wisataLngCtrl = TextEditingController(text: '98.6782');
  String _tripType = 'roundtrip';
  bool _loadingRekomendasi = false;
  String? _rekomendasiError;
  List<Map<String, dynamic>> _rekomendasiList = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.appState.isAuthenticated) {
        _loadTransportCatalog();
      }
      _consumePrefillNode();
    });
  }

  @override
  void didUpdateWidget(covariant PlannerTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _consumePrefillNode();
    if (widget.appState.isAuthenticated && !_transportLoaded && !_loadingTransport && _transportError == null) {
      _loadTransportCatalog();
    }
  }

  void _consumePrefillNode() {
    final prefill = widget.appState.prefillTarifAsalNodeId;
    if (prefill != null) {
      widget.appState.clearPrefillTarifNode();
      setState(() => _asalId = prefill);
      if (!_transportLoaded && !_loadingTransport && widget.appState.isAuthenticated) {
        _loadTransportCatalog();
      }
    }
  }

  @override
  void dispose() {
    _asalCtrl.dispose();
    _tujuanCtrl.dispose();
    _jamCtrl.dispose();
    _userLatCtrl.dispose();
    _userLngCtrl.dispose();
    _wisataNameCtrl.dispose();
    _wisataLatCtrl.dispose();
    _wisataLngCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTransportCatalog({bool force = false}) async {
    if (!force && (_transportLoaded || _loadingTransport)) return;
    if (!widget.appState.isAuthenticated) {
      setState(() => _transportError = 'Silakan masuk untuk mengakses layanan Transport API.');
      return;
    }
    setState(() {
      _loadingTransport = true;
      _transportError = null;
    });
    try {
      final results = await Future.wait([
        widget.appState.api.getTransportModes(),
        widget.appState.api.getTransportLokasi(),
      ]);
      if (!mounted) return;
      setState(() {
        _modes = extractApiList(results[0]['data'], ['transports', 'moda']);
        _locations = extractApiList(results[1]['data'], ['lokasi', 'locations']);
        _transportLoaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _transportError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingTransport = false);
    }
  }

  List<Map<String, dynamic>> get _filteredLocations {
    if (_nodeTypeFilter == 'ALL') return _locations;
    return _locations.where((l) {
      final tipe = (l['tipe'] ?? l['jenis'] ?? l['kategori'] ?? l['nama_lokasi'] ?? '')
          .toString()
          .toLowerCase();
      return tipe.contains(_nodeTypeFilter);
    }).toList();
  }

  Future<void> _submitTarif() async {
    if (!widget.appState.isAuthenticated) {
      await showAuthModal(context, widget.appState, initialMode: 'login');
      return;
    }
    final asalTxt = _asalCtrl.text.trim();
    final tujuanTxt = _tujuanCtrl.text.trim();
    if ((_asalId == null && asalTxt.isEmpty) || (_tujuanId == null && tujuanTxt.isEmpty)) {
      setState(() => _tarifError = 'Pilih simpul asal & tujuan (atau ketik nama lokasinya) terlebih dahulu.');
      return;
    }
    setState(() {
      _loadingTarif = true;
      _tarifError = null;
    });
    try {
      final q = <String, String>{
        'jam': _jamCtrl.text.trim().isEmpty ? '08:00' : _jamCtrl.text.trim(),
        if (_asalId != null) 'id_asal': _asalId.toString(),
        if (asalTxt.isNotEmpty) 'asal': asalTxt,
        if (_tujuanId != null) 'id_tujuan': _tujuanId.toString(),
        if (tujuanTxt.isNotEmpty) 'tujuan': tujuanTxt,
      };
      final resp = await widget.appState.api.getTransportTarif(q);
      final data = resp['data'] is Map ? Map<String, dynamic>.from(resp['data'] as Map) : <String, dynamic>{};
      var items = extractApiList(data, ['pilihan_transportasi', 'opsi', 'tarif', 'routes', 'hasil', 'results']);
      if (items.isEmpty &&
          (data.containsKey('tarif') ||
              data.containsKey('estimasi_tarif') ||
              data.containsKey('estimasi_biaya') ||
              data.containsKey('harga'))) {
        items = [data];
      }
      if (mounted) {
        setState(() {
          _tarifData = data;
          _tarifItems = items;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _tarifError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingTarif = false);
    }
  }

  Future<void> _submitRekomendasi() async {
    if (!widget.appState.isAuthenticated) {
      await showAuthModal(context, widget.appState, initialMode: 'login');
      return;
    }
    final uLat = double.tryParse(_userLatCtrl.text.trim());
    final uLng = double.tryParse(_userLngCtrl.text.trim());
    final wLat = double.tryParse(_wisataLatCtrl.text.trim());
    final wLng = double.tryParse(_wisataLngCtrl.text.trim());
    if (uLat == null || uLng == null || wLat == null || wLng == null) {
      setState(() => _rekomendasiError = 'Koordinat asal & tujuan wisata harus diisi angka valid.');
      return;
    }
    setState(() {
      _loadingRekomendasi = true;
      _rekomendasiError = null;
    });
    try {
      final resp = await widget.appState.api.getTransportRekomendasiWisata({
        'user_lat': uLat,
        'user_lng': uLng,
        'wisata_lat': wLat,
        'wisata_lng': wLng,
        'nama_wisata': _wisataNameCtrl.text.trim().isEmpty ? 'Destinasi Wisata' : _wisataNameCtrl.text.trim(),
        'trip_type': _tripType,
      });
      final raw = resp['data'];
      List<Map<String, dynamic>> list = [];
      if (raw is Map<String, dynamic>) {
        final hasStruct = raw.containsKey('ringkasan_biaya') ||
            raw.containsKey('rute_perjalanan') ||
            raw.containsKey('metadata');
        if (hasStruct) {
          list = [raw];
        } else {
          list = extractApiList(raw, ['rekomendasi', 'opsi', 'routes', 'rute', 'hasil']);
          if (list.isEmpty) list = [raw];
        }
      } else if (raw is List) {
        list = extractApiList(raw);
      }
      if (mounted) setState(() => _rekomendasiList = list.take(3).toList());
    } catch (e) {
      if (mounted) setState(() => _rekomendasiError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingRekomendasi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    final guides = appState.guides;
    if (guides.isEmpty) {
      return const Center(child: Text('Memuat data pemandu...'));
    }
    final g = appState.findGuide(appState.planGuideId) ?? guides.first;
    final days = appState.planDays;
    final pax = appState.planPax;
    final hTier = appState.planHotelTier;
    final tMode = appState.planTransportMode;
    final extEst = appState.appliedExternalTransport;

    final gCost = g.price * days;
    final int tCost;
    if (tMode == 'public_api' && extEst != null) {
      tCost = extEst.cost;
    } else {
      final transRate = tMode == 'hiace'
          ? 1250000
          : tMode == 'bus'
              ? 2600000
              : (tMode == 'self' || tMode == 'public_api')
                  ? 0
                  : 650000;
      tCost = transRate * days;
    }
    final hotelRate = hTier == 'none'
        ? 0
        : hTier == 'luxury'
            ? 1450000
            : hTier == 'budget'
                ? 420000
                : 750000;
    final hCost = hotelRate * ((pax + 1) ~/ 2) * math.max(1, days - 1);
    final cCost = pax * days * 75000;
    final total = gCost + tCost + hCost + cCost;
    final perPax = (total / pax).round();

    final isWide = MediaQuery.of(context).size.width >= 900;

    final formCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Kalkulator Trip & Itinerary',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: SumutColors.ink),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: g.id,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pemandu Wisata'),
            items: guides
                .map(
                  (item) => DropdownMenuItem(
                    value: item.id,
                    child: Text(
                      '${item.id} — ${item.name} (${SumutFormatters.formatIdr(item.price)})',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => appState.updatePlanner(guideId: v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StepperField(
                  label: 'Durasi (Hari)',
                  valueText: '$days Hari',
                  onMinus: () => appState.updatePlanner(days: days - 1),
                  onPlus: () => appState.updatePlanner(days: days + 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StepperField(
                  label: 'Peserta',
                  valueText: '$pax Orang',
                  onMinus: () => appState.updatePlanner(pax: pax - 1),
                  onPlus: () => appState.updatePlanner(pax: pax + 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: hTier,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Paket Hotel'),
            items: const [
              DropdownMenuItem(value: 'partner', child: Text('Hotel Mitra Guide (Rp 750rb/malam)', style: TextStyle(fontSize: 12))),
              DropdownMenuItem(value: 'luxury', child: Text('Hotel Bintang 5 VIP (Rp 1.45jt/malam)', style: TextStyle(fontSize: 12))),
              DropdownMenuItem(value: 'budget', child: Text('Budget / EcoLodge (Rp 420rb/malam)', style: TextStyle(fontSize: 12))),
              DropdownMenuItem(value: 'none', child: Text('Tanpa Menginap', style: TextStyle(fontSize: 12))),
            ],
            onChanged: (v) => appState.updatePlanner(hotelTier: v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: tMode,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Armada'),
            items: const [
              DropdownMenuItem(value: 'partner', child: Text('Armada Mitra Guide (Rp 650rb/hari)', style: TextStyle(fontSize: 12))),
              DropdownMenuItem(value: 'hiace', child: Text('Toyota HiAce Premio (Rp 1.25jt/hari)', style: TextStyle(fontSize: 12))),
              DropdownMenuItem(value: 'bus', child: Text('Big Bus 45-Seater (Rp 2.6jt/hari)', style: TextStyle(fontSize: 12))),
              DropdownMenuItem(value: 'public_api', child: Text('Transportasi Publik / Multi-Moda (Transport API)', style: TextStyle(fontSize: 12))),
              DropdownMenuItem(value: 'self', child: Text('Kendaraan Pribadi', style: TextStyle(fontSize: 12))),
            ],
            onChanged: (v) => appState.updatePlanner(transportMode: v),
          ),
          if (extEst != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SumutColors.emeraldBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SumutColors.emeraldBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Rute Transport API Diterapkan',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: SumutColors.emeraldText),
                      ),
                      InkWell(
                        onTap: appState.clearAppliedExternalTransport,
                        child: const Text(
                          'Reset',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: SumutColors.roseText),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${extEst.label} • ${SumutFormatters.formatIdr(extEst.cost)}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: SumutColors.ink),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: () async {
              if (!appState.isAuthenticated) {
                final ok = await showAuthModal(
                  context,
                  appState,
                  notice:
                      'Masuk atau daftar akun terlebih dahulu untuk memesan paket pemandu ${g.name} (${g.id}).',
                );
                if (!ok || !context.mounted) return;
              }
              await showGuideDetailSheet(
                context,
                appState,
                g,
                scrollToBooking: true,
                prefillDays: days,
                prefillGuests: pax,
              );
            },
            child: const Text('Booking Paket Ini'),
          ),
        ],
      ),
    );

    final summaryCol = Column(
      children: [
        Container(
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
                runSpacing: 8,
                children: [
                  Text(
                    'Paket ${g.specialization} ($days Hari • $pax Peserta)',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: SumutColors.ink),
                  ),
                  Text(
                    '${SumutFormatters.formatIdr(perPax)} / pax',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SumutColors.lokale),
                  ),
                ],
              ),
              const Divider(height: 22, color: Color(0xFFF1F5F9)),
              GridView.count(
                crossAxisCount: MediaQuery.of(context).size.width > 560 ? 2 : 1,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: MediaQuery.of(context).size.width > 560 ? 3.2 : 4.2,
                children: [
                  _BreakdownCard('Pemandu', g.name, SumutFormatters.formatIdr(gCost)),
                  _BreakdownCard(
                    'Armada',
                    tMode == 'self'
                        ? 'Kendaraan Pribadi'
                        : (tMode == 'public_api' && extEst != null)
                            ? extEst.label
                            : g.transportName,
                    SumutFormatters.formatIdr(tCost),
                  ),
                  _BreakdownCard('Hotel', hTier == 'none' ? 'Tanpa Menginap' : g.hotelName, SumutFormatters.formatIdr(hCost)),
                  _BreakdownCard('Kuliner', g.culinaryName, SumutFormatters.formatIdr(cCost)),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SumutColors.lokale,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Total Estimasi Keseluruhan',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      SumutFormatters.formatIdr(total),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: SumutColors.lokaleBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rencana Perjalanan Harian',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: SumutColors.ink),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: SumutColors.lokaleSoft.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SumutColors.lokaleBorder),
                ),
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 12.5, color: SumutColors.ink, height: 1.45),
                    children: [
                      const TextSpan(text: 'Hari 1: ', style: TextStyle(fontWeight: FontWeight.w800, color: SumutColors.lokale)),
                      TextSpan(
                        text: 'Penjemputan di ${SumutFormatters.formatDistrict(g.district)} menuju ${g.destName} & kuliner ${g.culinaryName}.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: SumutColors.sand.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 12.5, color: SumutColors.ink, height: 1.45),
                    children: [
                      TextSpan(
                        text: days > 1 ? 'Hari 2–$days: ' : 'Sore – Malam: ',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: SumutColors.ink),
                      ),
                      TextSpan(
                        text: 'Eksplorasi ${g.specialization} bersama ${g.name}, ${hTier == 'none' ? 'tanpa menginap' : 'menginap di ${g.hotelName}'}.',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 28 : 14, vertical: 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: formCard),
                        const SizedBox(width: 20),
                        Expanded(flex: 7, child: summaryCol),
                      ],
                    )
                  : Column(
                      children: [
                        formCard,
                        const SizedBox(height: 16),
                        summaryCol,
                      ],
                    ),
              const SizedBox(height: 22),
              _buildTransportApiSection(appState, g, isWide),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransportApiSection(SumutGoState appState, TourGuide g, bool isWide) {
    final tarifPanel = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('HAVERSINE & ESTIMASI TERMURAH', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
                  Text('Kalkulator Tarif Antar Titik Simpul', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: SumutColors.ink)),
                ],
              ),
              DropdownButtonHideUnderline(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: SumutColors.lokaleSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: SumutColors.lokaleBorder),
                  ),
                  child: DropdownButton<String>(
                    value: _nodeTypeFilter,
                    isDense: true,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: SumutColors.ink),
                    items: const [
                      DropdownMenuItem(value: 'ALL', child: Text('Semua Tipe')),
                      DropdownMenuItem(value: 'bandara', child: Text('Bandara')),
                      DropdownMenuItem(value: 'stasiun', child: Text('Stasiun')),
                      DropdownMenuItem(value: 'terminal', child: Text('Terminal')),
                      DropdownMenuItem(value: 'halte', child: Text('Halte')),
                      DropdownMenuItem(value: 'pelabuhan', child: Text('Pelabuhan')),
                    ],
                    onChanged: (v) => setState(() {
                      _nodeTypeFilter = v ?? 'ALL';
                      _asalId = null;
                      _tujuanId = null;
                    }),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: Color(0xFFF1F5F9)),
          DropdownButtonFormField<int?>(
            initialValue: _filteredLocations.any((l) => int.tryParse('${l['id']}') == _asalId) ? _asalId : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Titik Simpul Asal'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Pilih simpul asal...', style: TextStyle(fontSize: 12))),
              ..._filteredLocations.map((l) {
                final id = int.tryParse('${l['id']}');
                return DropdownMenuItem<int?>(
                  value: id,
                  child: Text('${l['nama_lokasi'] ?? '-'} (${l['tipe'] ?? 'simpul'})', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                );
              }),
            ],
            onChanged: (v) => setState(() => _asalId = v),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _asalCtrl,
            decoration: const InputDecoration(hintText: 'Atau ketik nama asal (opsional)', isDense: true),
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            initialValue: _filteredLocations.any((l) => int.tryParse('${l['id']}') == _tujuanId) ? _tujuanId : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Titik Simpul Tujuan'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Pilih simpul tujuan...', style: TextStyle(fontSize: 12))),
              ..._filteredLocations.map((l) {
                final id = int.tryParse('${l['id']}');
                return DropdownMenuItem<int?>(
                  value: id,
                  child: Text('${l['nama_lokasi'] ?? '-'} (${l['tipe'] ?? 'simpul'})', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                );
              }),
            ],
            onChanged: (v) => setState(() => _tujuanId = v),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _tujuanCtrl,
            decoration: const InputDecoration(hintText: 'Atau ketik nama tujuan (opsional)', isDense: true),
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _jamCtrl,
                  decoration: const InputDecoration(labelText: 'Jam', isDense: true),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  final tmpId = _asalId;
                  final tmpTxt = _asalCtrl.text;
                  setState(() {
                    _asalId = _tujuanId;
                    _tujuanId = tmpId;
                    _asalCtrl.text = _tujuanCtrl.text;
                    _tujuanCtrl.text = tmpTxt;
                  });
                },
                style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                child: const Text('⇄ Tukar', style: TextStyle(fontSize: 11.5)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: _loadingTarif ? null : _submitTarif,
                  child: Text(_loadingTarif ? 'Menghitung...' : 'Hitung Tarif', style: const TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
          if (_tarifError != null) ...[
            const SizedBox(height: 10),
            Text(_tarifError!, style: const TextStyle(fontSize: 11.5, color: SumutColors.roseText, fontWeight: FontWeight.w600)),
          ],
          if (_tarifItems.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (_tarifData?['rute'] is Map && (_tarifData!['rute']['jarak_km'] != null))
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: SumutColors.lokaleSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Jarak Haversine: ${double.tryParse('${_tarifData!['rute']['jarak_km']}')?.toStringAsFixed(2) ?? '-'} km',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: SumutColors.lokale),
                ),
              ),
            ..._tarifItems.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final moda = (item['jenis_transport'] ?? item['jenis'] ?? item['moda'] ?? 'Transportasi Publik').toString();
              final penyedia = (item['penyedia'] ?? item['nama_penyedia'] ?? '').toString();
              final cost = (double.tryParse('${item['estimasi_tarif'] ?? item['tarif'] ?? item['estimasi_biaya'] ?? item['harga'] ?? 0}') ?? 0).round();
              final label = penyedia.isNotEmpty ? '$moda ($penyedia)' : moda;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: idx == 0 ? SumutColors.lokaleSoft.withValues(alpha: 0.5) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: idx == 0 ? SumutColors.lokale : SumutColors.lokaleBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.ink)),
                          Text(
                            (item['estimasi_tarif_format'] ?? SumutFormatters.formatIdr(cost)).toString(),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: SumutColors.lokale),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        appState.applyExternalTransportEstimate(
                          ExternalTransportEstimate(
                            source: 'tarif',
                            label: label,
                            cost: cost,
                          ),
                        );
                        showSumutToast(context, 'Estimasi "$label" diterapkan ke Kalkulator Trip!');
                      },
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                      child: const Text('Terapkan', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );

    final rekomendasiPanel = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('RUTE MULTI-MODA WISATA', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
                  Text('Rekomendasi Transportasi ke Destinasi', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: SumutColors.ink)),
                ],
              ),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _wisataNameCtrl.text = g.destName.isNotEmpty ? g.destName : g.name;
                    _wisataLatCtrl.text = g.lat.toStringAsFixed(6);
                    _wisataLngCtrl.text = g.lng.toStringAsFixed(6);
                  });
                },
                style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                child: const Text('Ikuti Pemandu', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
          const Divider(height: 20, color: Color(0xFFF1F5F9)),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text('Koordinat Asal Anda', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: SumutColors.ink)),
              TextButton(
                onPressed: () {
                  setState(() {
                    _userLatCtrl.text = appState.refLat.toStringAsFixed(6);
                    _userLngCtrl.text = appState.refLng.toStringAsFixed(6);
                  });
                },
                child: const Text('Pakai Titik Peta', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _userLatCtrl,
                  decoration: const InputDecoration(labelText: 'user_lat', isDense: true),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _userLngCtrl,
                  decoration: const InputDecoration(labelText: 'user_lng', isDense: true),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text('Tujuan Wisata', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: SumutColors.ink)),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _tripType,
                  isDense: true,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: SumutColors.lokale),
                  items: const [
                    DropdownMenuItem(value: 'roundtrip', child: Text('Pergi–Pulang (PP)')),
                    DropdownMenuItem(value: 'oneway', child: Text('Sekali Jalan')),
                  ],
                  onChanged: (v) => setState(() => _tripType = v ?? 'roundtrip'),
                ),
              ),
            ],
          ),
          TextField(
            controller: _wisataNameCtrl,
            decoration: const InputDecoration(labelText: 'Nama Destinasi', isDense: true),
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _wisataLatCtrl,
                  decoration: const InputDecoration(labelText: 'wisata_lat', isDense: true),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _wisataLngCtrl,
                  decoration: const InputDecoration(labelText: 'wisata_lng', isDense: true),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _loadingRekomendasi ? null : _submitRekomendasi,
            child: Text(_loadingRekomendasi ? 'Mencari Rute...' : 'Cari Rekomendasi Rute', style: const TextStyle(fontSize: 12)),
          ),
          if (_rekomendasiError != null) ...[
            const SizedBox(height: 10),
            Text(_rekomendasiError!, style: const TextStyle(fontSize: 11.5, color: SumutColors.roseText, fontWeight: FontWeight.w600)),
          ],
          if (_rekomendasiList.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._rekomendasiList.map((rec) {
              final meta = rec['metadata'] is Map ? Map<String, dynamic>.from(rec['metadata'] as Map) : <String, dynamic>{};
              final costSum = rec['ringkasan_biaya'] is Map ? Map<String, dynamic>.from(rec['ringkasan_biaya'] as Map) : <String, dynamic>{};
              final totalCost = (double.tryParse('${costSum['total_biaya_estimasi'] ?? rec['total_biaya'] ?? rec['estimasi_biaya'] ?? rec['tarif'] ?? 0}') ?? 0).round();
              final totalText = (costSum['total_biaya_format'] ?? SumutFormatters.formatIdr(totalCost)).toString();
              final destLabel = (meta['nama_wisata'] ?? _wisataNameCtrl.text).toString();
              final ringkas = (rec['ringkasan'] ?? 'Rute ${_tripType == 'roundtrip' ? 'PP' : 'Oneway'} ke $destLabel').toString();
              final label = 'Multi-Moda ${_tripType == 'roundtrip' ? 'PP' : 'Oneway'} ($destLabel)';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SumutColors.lokaleSoft.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SumutColors.lokaleBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(ringkas, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.ink)),
                        ),
                        Text(totalText, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
                      ],
                    ),
                    if (costSum['keterangan'] != null) ...[
                      const SizedBox(height: 4),
                      Text('${costSum['keterangan']}', style: const TextStyle(fontSize: 11, color: SumutColors.muted)),
                    ],
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        onPressed: () {
                          appState.applyExternalTransportEstimate(
                            ExternalTransportEstimate(
                              source: 'rekomendasi',
                              label: label,
                              cost: totalCost,
                            ),
                          );
                          showSumutToast(context, 'Estimasi "$label" diterapkan ke Kalkulator Trip!');
                        },
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
                        child: const Text('Pakai Estimasi Rute Ini', style: TextStyle(fontSize: 11)),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: SumutColors.lokaleBorder),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('INTEGRASI REST API TRANSPORTASI', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
                  const Text('Tarif Simpul & Rekomendasi Rute Multi-Moda', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: SumutColors.ink)),
                  const SizedBox(height: 4),
                  if (_modes.isNotEmpty)
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: _modes.map((m) {
                        final name = (m['jenis_transport'] ?? m['nama'] ?? m['moda'] ?? 'Moda').toString();
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: SumutColors.lokaleSoft,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: SumutColors.lokaleBorder),
                          ),
                          child: Text(name, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: SumutColors.lokale)),
                        );
                      }).toList(),
                    )
                  else if (_transportError != null)
                    Text(_transportError!, style: const TextStyle(fontSize: 11, color: SumutColors.amberText, fontWeight: FontWeight.w600)),
                ],
              ),
              OutlinedButton(
                onPressed: _loadingTransport ? null : () => _loadTransportCatalog(force: true),
                style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                child: Text(_loadingTransport ? 'Memuat...' : 'Muat Ulang Data Transport', style: const TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: tarifPanel),
              const SizedBox(width: 18),
              Expanded(child: rekomendasiPanel),
            ],
          )
        else ...[
          tarifPanel,
          const SizedBox(height: 16),
          rekomendasiPanel,
        ],
      ],
    );
  }
}

class _StepperField extends StatelessWidget {
  final String label;
  final String valueText;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  const _StepperField({
    required this.label,
    required this.valueText,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: SumutColors.muted)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: onMinus,
                child: const Icon(Icons.remove_circle_outline, size: 20, color: SumutColors.lokale),
              ),
              Expanded(
                child: Text(
                  valueText,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
              ),
              InkWell(
                onTap: onPlus,
                child: const Icon(Icons.add_circle_outline, size: 20, color: SumutColors.lokale),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  final String label;
  final String title;
  final String cost;

  const _BreakdownCard(this.label, this.title, this.cost);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: const TextStyle(fontSize: 10.5, color: SumutColors.muted)),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.ink)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(cost, style: const TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
        ],
      ),
    );
  }
}
