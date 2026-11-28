import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import '../widgets/auth_modal.dart';
import '../widgets/blur_gate_box.dart';
import '../widgets/guide_detail_sheet.dart';

class MapTab extends StatefulWidget {
  final SumutGoState appState;

  const MapTab({super.key, required this.appState});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  final MapController _mapController = MapController();

  static const _landmarks = [
    (lat: 3.5612, lng: 98.6564, chip: '📍 Polmed', label: 'Kampus Politeknik Negeri Medan (Polmed)'),
    (lat: 3.5896, lng: 98.6738, chip: '📍 Merdeka Walk', label: 'Stasiun Besar Medan / Merdeka Walk'),
    (lat: 3.5752, lng: 98.6837, chip: '📍 Istana Maimun', label: 'Istana Maimun'),
    (lat: 3.6422, lng: 98.8853, chip: '✈️ Kualanamu', label: 'Bandara Kualanamu (KNO)'),
  ];

  void _selectLandmark(double lat, double lng, String label) {
    widget.appState.setMapReference(lat, lng, label);
    _mapController.move(LatLng(lat, lng), 12.5);
  }

  void _focusGuide(TourGuide g) {
    widget.appState.setSelectedMapGuide(g.id);
    _mapController.move(LatLng(g.lat, g.lng), 14.5);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final ranked = state.rankedMapGuides;
    final selectedGuide = state.selectedMapGuideId != null
        ? state.findGuide(state.selectedMapGuideId!)
        : null;
    final isWide = MediaQuery.of(context).size.width >= 900;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 28 : 14, vertical: 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: SumutColors.lokaleBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 12,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PETA SEBARAN ${state.guides.length} BASECAMP MEDAN',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: SumutColors.lokale,
                          ),
                        ),
                        const Text(
                          'Cari Pemandu Wisata Terdekat',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: SumutColors.ink,
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _landmarks.map((lm) {
                        final active = state.refLabel == lm.label;
                        return InkWell(
                          onTap: () => _selectLandmark(lm.lat, lm.lng, lm.label),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? SumutColors.lokale : SumutColors.lokaleSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              lm.chip,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: active ? Colors.white : SumutColors.lokale,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const Divider(height: 24, color: Color(0xFFF1F5F9)),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 8, child: _buildMapArea(state, ranked, selectedGuide, 430)),
                      const SizedBox(width: 18),
                      Expanded(flex: 4, child: _buildNearestList(state, ranked, 430)),
                    ],
                  )
                else ...[
                  _buildMapArea(state, ranked, selectedGuide, 340),
                  const SizedBox(height: 16),
                  _buildNearestList(state, ranked, 340),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMapArea(
    SumutGoState state,
    List<({TourGuide guide, double distanceKm})> ranked,
    TourGuide? selectedGuide,
    double mapHeight,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: mapHeight,
            decoration: BoxDecoration(
              border: Border.all(color: SumutColors.lokaleBorder),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: LatLng(state.refLat, state.refLng),
                    initialZoom: 12.2,
                    onTap: (_, point) {
                      final lat = double.parse(point.latitude.toStringAsFixed(4));
                      final lng = double.parse(point.longitude.toStringAsFixed(4));
                      state.setMapReference(lat, lng, 'Titik Peta ($lat, $lng)');
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
                      userAgentPackageName: 'com.sumutgo.app',
                    ),
                    MarkerLayer(
                      markers: [
                        // Reference Pickup Point
                        Marker(
                          point: LatLng(state.refLat, state.refLng),
                          width: 30,
                          height: 30,
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B),
                              shape: BoxShape.circle,
                              border: Border.all(color: SumutColors.ink, width: 2.5),
                            ),
                            child: const Icon(Icons.my_location_rounded, size: 15, color: SumutColors.ink),
                          ),
                        ),
                        // Guide Markers
                        ...ranked.map((item) {
                          final g = item.guide;
                          final isSelected = state.selectedMapGuideId == g.id;
                          final isAvail = g.status == 'Tersedia';
                          return Marker(
                            point: LatLng(g.lat, g.lng),
                            width: isSelected ? 26 : 18,
                            height: isSelected ? 26 : 18,
                            child: GestureDetector(
                              onTap: () => state.setSelectedMapGuide(g.id),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isAvail ? SumutColors.lokale : const Color(0xFFE11D48),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected ? SumutColors.ink : Colors.white,
                                    width: isSelected ? 3 : 2,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ),
                // Selected Guide Popup Overlay Card
                if (selectedGuide != null)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: _SelectedMapGuideCard(
                      guide: selectedGuide,
                      distanceKm: SumutFormatters.haversineKm(
                        state.refLat,
                        state.refLng,
                        selectedGuide.lat,
                        selectedGuide.lng,
                      ),
                      isAuthenticated: state.isAuthenticated,
                      onClose: () => state.setSelectedMapGuide(null),
                      onOpenDetail: () => showGuideDetailSheet(context, state, selectedGuide),
                      onLogin: () => showAuthModal(context, state, initialMode: 'login'),
                      onRegister: () => showAuthModal(context, state, initialMode: 'register'),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 11.5, color: SumutColors.muted),
            children: [
              const TextSpan(text: 'Titik Jemput (Tap peta untuk ubah): '),
              TextSpan(
                text: state.refLabel,
                style: const TextStyle(fontWeight: FontWeight.w800, color: SumutColors.lokale),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNearestList(
    SumutGoState state,
    List<({TourGuide guide, double distanceKm})> ranked,
    double listHeight,
  ) {
    final top = ranked.take(12).toList();
    return Container(
      height: listHeight,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'PEMANDU TERDEKAT',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: SumutColors.lokaleDeep),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: state.mapOnlyAvailable,
                    activeColor: SumutColors.lokale,
                    visualDensity: VisualDensity.compact,
                    onChanged: (v) => state.setMapOnlyAvailable(v ?? true),
                  ),
                  const Text('Hanya Tersedia', style: TextStyle(fontSize: 11, color: SumutColors.ink)),
                ],
              ),
            ],
          ),
          const Divider(height: 12, color: SumutColors.lokaleBorder),
          Expanded(
            child: top.isEmpty
                ? const Center(
                    child: Text('Tidak ada pemandu sesuai filter.', style: TextStyle(fontSize: 12, color: SumutColors.muted)),
                  )
                : ListView.separated(
                    itemCount: top.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (ctx, i) {
                      final item = top[i];
                      final g = item.guide;
                      final isSelected = state.selectedMapGuideId == g.id;
                      return InkWell(
                        onTap: () => _focusGuide(g),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? SumutColors.lokale : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '#${i + 1} ${g.name}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.ink),
                                    ),
                                    Text(
                                      '${SumutFormatters.formatDistrict(g.district)} • ${g.status}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 10.5, color: SumutColors.muted),
                                    ),
                                    Text(
                                      '★ ${g.rating.toStringAsFixed(1)} • ${SumutFormatters.formatIdr(g.price)}/hr',
                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: SumutColors.lokale),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${item.distanceKm.toStringAsFixed(2)} km',
                                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11, fontWeight: FontWeight.w800, color: SumutColors.lokale),
                                  ),
                                  const SizedBox(height: 4),
                                  InkWell(
                                    onTap: () {
                                      _focusGuide(g);
                                      showGuideDetailSheet(context, state, g);
                                    },
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: SumutColors.lokale,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'Pilih',
                                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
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
          ),
        ],
      ),
    );
  }
}

class _SelectedMapGuideCard extends StatelessWidget {
  final TourGuide guide;
  final double distanceKm;
  final bool isAuthenticated;
  final VoidCallback onClose;
  final VoidCallback onOpenDetail;
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  const _SelectedMapGuideCard({
    required this.guide,
    required this.distanceKm,
    required this.isAuthenticated,
    required this.onClose,
    required this.onOpenDetail,
    required this.onLogin,
    required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SumutColors.lokaleBorder),
        boxShadow: [
          BoxShadow(
            color: SumutColors.ink.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: SumutColors.lokaleSoft, borderRadius: BorderRadius.circular(999)),
                child: Text(guide.id, style: const TextStyle(fontFamily: 'monospace', fontSize: 10.5, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
              ),
              const SizedBox(width: 6),
              StatusPill(label: guide.status, style: StatusBadgeStyle.forGuideStatus(guide.status), fontSize: 9.5),
              const Spacer(),
              InkWell(
                onTap: onClose,
                child: const Icon(Icons.close_rounded, size: 18, color: SumutColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(guide.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: SumutColors.ink)),
          Text(
            '★ ${guide.rating.toStringAsFixed(1)} • ${distanceKm.toStringAsFixed(2)} km dari titik jemput • ${guide.destName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: SumutColors.lokale, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          if (isAuthenticated)
            Text('Basecamp: ${guide.address}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: SumutColors.muted))
          else
            BlurGateBox(
              isUnlocked: false,
              compact: true,
              title: 'Masuk untuk lihat alamat basecamp',
              onLoginTap: onLogin,
              onRegisterTap: onRegister,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Text('Basecamp: ${guide.address}', style: const TextStyle(fontSize: 11)),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${SumutFormatters.formatIdr(guide.price)} / hari',
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, fontWeight: FontWeight.w800, color: SumutColors.lokale),
              ),
              ElevatedButton(
                onPressed: onOpenDetail,
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7)),
                child: const Text('Detail', style: TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
