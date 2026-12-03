import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import '../widgets/auth_modal.dart';
import '../widgets/blur_gate_box.dart';
import '../widgets/guide_card.dart';
import '../widgets/guide_detail_sheet.dart';

class DirectoryTab extends StatefulWidget {
  final SumutGoState appState;

  const DirectoryTab({super.key, required this.appState});

  @override
  State<DirectoryTab> createState() => _DirectoryTabState();
}

class _DirectoryTabState extends State<DirectoryTab> {
  final ScrollController _scrollCtrl = ScrollController();
  final GlobalKey _catalogKey = GlobalKey();
  late final TextEditingController _searchCtrl;
  bool _shufflingFavorit = false;
  List<Map<String, dynamic>> _shuffledFavorit = [];

  Future<void> _shuffleFavoritDestinasi() async {
    if (_shufflingFavorit) return;
    setState(() => _shufflingFavorit = true);
    try {
      final randPage = math.Random().nextInt(14) + 1;
      var resp = await widget.appState.api.getJejakSumutDestinasi(batas: 24, halaman: randPage);
      var pool = extractApiList(resp['data']);
      if (pool.length < 4 && randPage != 1) {
        resp = await widget.appState.api.getJejakSumutDestinasi(batas: 24, halaman: 1);
        pool = extractApiList(resp['data']);
      }
      final withPhoto = pool
          .where((w) => (w['foto_url'] ?? w['foto_utama'] ?? '').toString().trim().isNotEmpty)
          .toList();
      final source = withPhoto.length >= 4 ? withPhoto : pool;
      if (source.isNotEmpty) {
        source.shuffle();
        if (mounted) {
          setState(() => _shuffledFavorit = source.take(4).toList());
        }
      }
    } catch (_) {
      if (mounted) {
        showSumutToast(context, 'Gagal mengacak destinasi dari JejakSumut.', tone: 'info');
      }
    } finally {
      if (mounted) setState(() => _shufflingFavorit = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.appState.search);
  }

  @override
  void didUpdateWidget(covariant DirectoryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_searchCtrl.text != widget.appState.search) {
      _searchCtrl.text = widget.appState.search;
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _scrollToCatalog() {
    final ctx = _catalogKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _handleBookGuide(TourGuide g) async {
    if (!widget.appState.isAuthenticated) {
      final ok = await showAuthModal(
        context,
        widget.appState,
        initialMode: 'login',
        notice:
            'Masuk atau daftar akun terlebih dahulu untuk memesan pemandu ${g.name} (${g.id}). Setelah masuk, Anda akan langsung diarahkan ke formulir pemesanan.',
      );
      if (!ok || !mounted) return;
    }
    await showGuideDetailSheet(context, widget.appState, g, scrollToBooking: true);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    if (_searchCtrl.text != state.search) {
      _searchCtrl.text = state.search;
    }

    final allGuides = state.guides;
    final filtered = state.filteredGuides;
    final availCount = allGuides.where((g) => g.status == 'Tersedia').length;
    final totalReviews = allGuides.fold<int>(0, (sum, g) => sum + g.reviews);
    final avgAll = allGuides.isEmpty
        ? 4.74
        : allGuides.fold<double>(0, (s, g) => s + g.rating) / allGuides.length;
    final avgFiltered = filtered.isEmpty
        ? 0.0
        : filtered.fold<double>(0, (s, g) => s + g.rating) / filtered.length;
    final districts = state.availableDistricts;
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 900;

    return SingleChildScrollView(
      controller: _scrollCtrl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // HERO SECTION
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  SumutColors.lokaleSoft.withValues(alpha: 0.75),
                  Colors.white,
                ],
              ),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 32 : 16,
              vertical: isWide ? 36 : 22,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  children: [
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: _buildHeroText(allGuides.length)),
                          const SizedBox(width: 36),
                          Expanded(child: _buildHeroImage(availCount)),
                        ],
                      )
                    else ...[
                      _buildHeroText(allGuides.length),
                      const SizedBox(height: 22),
                      _buildHeroImage(availCount),
                    ],
                    const SizedBox(height: 28),
                    // STATS STRIP
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: SumutColors.lokaleBorder),
                        boxShadow: [
                          BoxShadow(
                            color: SumutColors.lokale.withValues(alpha: 0.05),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: isWide
                          ? Row(
                              children: [
                                Expanded(child: _StatTile('${districts.length}', 'Kecamatan Medan')),
                                Expanded(child: _StatTile('${SumutFormatters.formatInt(totalReviews)}+', 'Ulasan Teman Jalan')),
                                Expanded(child: _StatTile('${allGuides.length}', 'Pemandu Resmi')),
                                Expanded(child: _StatTile('${state.master.languages.length}', 'Bahasa Dikuasai')),
                              ],
                            )
                          : Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: _StatTile('${districts.length}', 'Kecamatan Medan')),
                                    const SizedBox(width: 8),
                                    Expanded(child: _StatTile('${SumutFormatters.formatInt(totalReviews)}+', 'Ulasan Teman Jalan')),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(child: _StatTile('${allGuides.length}', 'Pemandu Resmi')),
                                    const SizedBox(width: 8),
                                    Expanded(child: _StatTile('${state.master.languages.length}', 'Bahasa Dikuasai')),
                                  ],
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // FAVORIT TEMAN JALAN
          Container(
            color: SumutColors.sand.withValues(alpha: 0.65),
            padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 34),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      runSpacing: 10,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DESTINASI PILIHAN',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8,
                                color: SumutColors.lokale,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Favorit Teman Jalan',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: SumutColors.ink,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Pilih salah satu destinasi favorit untuk langsung melihat pemandu spesialisnya.',
                              style: TextStyle(fontSize: 12.5, color: SumutColors.muted),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _shufflingFavorit ? null : _shuffleFavoritDestinasi,
                              icon: _shufflingFavorit
                                  ? const SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.shuffle_rounded, size: 15),
                              label: const Text('Acak Destinasi', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SumutColors.lokale,
                                backgroundColor: Colors.white,
                                side: const BorderSide(color: SumutColors.lokaleBorder),
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              ),
                            ),
                            TextButton(
                              onPressed: () => state.switchTab(2),
                              child: const Text(
                                'Hitung Estimasi Biaya Trip →',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.lokale),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    GridView.count(
                      crossAxisCount: width >= 1024 ? 4 : (width >= 600 ? 2 : 1),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: width >= 1024 ? 0.85 : (width >= 600 ? 0.95 : 1.25),
                      children: _shuffledFavorit.isNotEmpty
                          ? List.generate(_shuffledFavorit.length, (i) {
                              final w = _shuffledFavorit[i];
                              final nama = (w['nama'] ?? 'Destinasi Sumut').toString().trim();
                              final kategori = (w['kategori'] ?? 'Wisata Sumut').toString().trim();
                              final kota = (w['nama_kabupaten_kota'] ?? w['kota'] ?? 'Sumatera Utara').toString().trim();
                              final fotoUrl = (w['foto_url'] ?? w['foto_utama'] ?? '').toString().trim();
                              final rawDesc = (w['deskripsi'] ?? w['alamat'] ?? kota).toString().trim();
                              final fallbackImgs = [
                                'assets/img/card_toba.jpg',
                                'assets/img/card_tangkahan.jpg',
                                'assets/img/card_sipisopiso.jpg',
                                'assets/img/card_heritage.jpg',
                              ];
                              return _QuickDestCard(
                                imagePath: fallbackImgs[i % fallbackImgs.length],
                                imageUrl: fotoUrl.isNotEmpty ? fotoUrl : null,
                                tag: '$kategori • $kota',
                                title: nama,
                                subtitle: rawDesc,
                                onTap: () {
                                  final kws = <String>[
                                    ...nama.split(RegExp(r'[\s,/()-]+')),
                                    ...kota.replaceFirst(RegExp(r'^(Kabupaten|Kota)\s+', caseSensitive: false), '').split(RegExp(r'[\s,/()-]+')),
                                    ...kategori.split(RegExp(r'[\s,/()-]+')),
                                  ];
                                  state.filterByWisataFavorite(nama, kws);
                                  _scrollToCatalog();
                                },
                              );
                            })
                          : [
                        _QuickDestCard(
                          imagePath: 'assets/img/card_toba.jpg',
                          tag: 'Wisata Alam & Budaya',
                          title: 'Danau Toba & Holbung',
                          subtitle: 'Panorama Kaldera Toba & budaya Batak Samosir.',
                          onTap: () {
                            state.filterByQuickSearch('Danau Toba');
                            _scrollToCatalog();
                          },
                        ),
                        _QuickDestCard(
                          imagePath: 'assets/img/card_tangkahan.jpg',
                          tag: 'Ekowisata Hutan Tropis',
                          title: 'Tangkahan & Leuser',
                          subtitle: 'Konservasi gajah Sumatera & trekking orangutan.',
                          onTap: () {
                            state.filterByQuickSearch('Tangkahan');
                            _scrollToCatalog();
                          },
                        ),
                        _QuickDestCard(
                          imagePath: 'assets/img/card_sipisopiso.jpg',
                          tag: 'Dataran Tinggi Karo',
                          title: 'Berastagi & Sipiso-piso',
                          subtitle: 'Dataran tinggi Karo, Sibayak & air terjun ikonik.',
                          onTap: () {
                            state.filterByQuickSearch('Sipiso-piso');
                            _scrollToCatalog();
                          },
                        ),
                        _QuickDestCard(
                          imagePath: 'assets/img/card_heritage.jpg',
                          tag: 'Sejarah & Kuliner Kota',
                          title: 'Kesawan & Istana Maimun',
                          subtitle: 'Jejak Kesultanan Deli, Tjong A Fie & kuliner khas.',
                          onTap: () {
                            state.filterByQuickSearch('Maimun');
                            _scrollToCatalog();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // KATALOG PEMANDU RESMI
          Container(
            key: _catalogKey,
            color: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 34),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      runSpacing: 12,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'KATALOG PEMANDU RESMI',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8,
                                color: SumutColors.lokale,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Temukan Teman Jalanmu di Medan',
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                color: SumutColors.ink,
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: SumutColors.lokaleSoft,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: SumutColors.lokaleBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _ViewModeBtn(
                                    label: 'Grid Kartu',
                                    active: state.viewMode == 'cards',
                                    onTap: () => state.setViewMode('cards'),
                                  ),
                                  _ViewModeBtn(
                                    label: 'Tabel Data',
                                    active: state.viewMode == 'table',
                                    onTap: () => state.setViewMode('table'),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton(
                              onPressed: state.resetFilters,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SumutColors.ink,
                                backgroundColor: const Color(0xFFF1F5F9),
                                side: BorderSide.none,
                                shape: const StadiumBorder(),
                              ),
                              child: const Text('Reset Filter', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Filter Panel
                    _buildFilterPanel(state, districts, filtered.length, avgFiltered),
                    const SizedBox(height: 14),
                    // Guest Gate Notice
                    if (!state.isAuthenticated) _buildGuestNoticeBanner(),
                    if (state.favoritMatchWisataName != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: SumutColors.emeraldBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: SumutColors.emeraldBorder),
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          runSpacing: 8,
                          children: [
                            Text(
                              'Menampilkan pemandu spesialis yang cocok untuk destinasi ${state.favoritMatchWisataName}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: SumutColors.emeraldText),
                            ),
                            OutlinedButton(
                              onPressed: state.clearFavoritMatch,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SumutColors.emeraldText,
                                backgroundColor: Colors.white,
                                side: const BorderSide(color: SumutColors.emeraldBorder),
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              ),
                              child: const Text('Tampilkan Semua Pemandu', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    // Directory Results
                    if (filtered.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
                        decoration: BoxDecoration(
                          color: SumutColors.lokaleSoft.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: SumutColors.lokaleBorder),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Tidak ada pemandu yang cocok dengan pencarian Anda.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: SumutColors.ink),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: state.resetFilters,
                              child: Text('Tampilkan Semua ${allGuides.length} Pemandu'),
                            ),
                          ],
                        ),
                      )
                    else if (state.viewMode == 'cards')
                      LayoutBuilder(
                        builder: (ctx, c) {
                          final cols = c.maxWidth >= 1000 ? 3 : (c.maxWidth >= 640 ? 2 : 1);
                          if (cols == 1) {
                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 14),
                              itemBuilder: (ctx, i) => _buildGuideCard(filtered[i]),
                            );
                          }
                          final cardWidth = (c.maxWidth - (cols - 1) * 16) / cols;
                          return Wrap(
                            spacing: 16,
                            runSpacing: 16,
                            children: filtered
                                .map((g) => SizedBox(width: cardWidth, child: _buildGuideCard(g)))
                                .toList(),
                          );
                        },
                      )
                    else
                      _buildTableView(filtered, state.isAuthenticated),
                  ],
                ),
              ),
            ),
          ),

          // CERTIFICATION SECTION
          Container(
            color: SumutColors.lokaleSoft.withValues(alpha: 0.5),
            padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 34),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: SumutColors.lokaleBorder),
                  ),
                  child: Wrap(
                    spacing: 24,
                    runSpacing: 18,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        width: isWide ? 240 : double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: SumutColors.lokaleSoft,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: SumutColors.lokaleBorder),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                color: SumutColors.lokale,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 28),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'STANDAR LAYANAN RESMI',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.lokale),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Rata-Rata Rating ${avgAll.toStringAsFixed(2)} / 5.0 ★',
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: SumutColors.muted),
                            ),
                          ],
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: isWide ? 640 : double.infinity),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Sertifikasi & Jaminan Kualitas Pemandu',
                              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: SumutColors.ink),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Kami berkomitmen memberikan pengalaman perjalanan terbaik di Medan dan Sumatera Utara. Seluruh ${allGuides.length} pemandu terverifikasi, tersebar di ${districts.length} kecamatan, menguasai ${state.master.languages.length} bahasa, serta terintegrasi dengan mitra Wisata, Kuliner, Hotel, dan Transportasi.',
                              style: const TextStyle(fontSize: 13, color: SumutColors.muted, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // PARTNERSHIP BANNER
          Container(
            color: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 34),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Container(
                  padding: EdgeInsets.all(isWide ? 36 : 24),
                  decoration: BoxDecoration(
                    color: SumutColors.lokale,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: SumutColors.lokale.withValues(alpha: 0.25),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 18,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PAKET WISATA LENGKAP SUMATERA UTARA',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8,
                                color: Color(0xFFBAE6FD),
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Jelajah Sumut Lebih Nyaman & Terencana',
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.2,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Setiap pemandu SumutGO telah terhubung dengan rekomendasi destinasi wisata unggulan, kuliner autentik, penginapan terpercaya, serta armada transportasi nyaman.',
                              style: TextStyle(fontSize: 13, color: Color(0xFFF0F9FF), height: 1.5),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => state.switchTab(3),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: SumutColors.lokale,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        ),
                        child: const Text('Lihat Daftar Destinasi & Mitra', style: TextStyle(fontSize: 13)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // FOOTER
          Container(
            color: SumutColors.lokaleDeep,
            padding: EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
                        children: [
                          TextSpan(text: 'Sumut'),
                          TextSpan(text: 'GO', style: TextStyle(color: Color(0xFF7DD3FC))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Dari Kota Medan hingga ke Danau Toba dan Bukit Lawang, kami tumbuh jadi teman perjalanan yang setia menemani setiap langkah wisatamu.',
                      style: TextStyle(fontSize: 12, color: Color(0xFFE0F2FE), height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Politeknik Negeri Medan, Padang Bulan, Kota Medan • ${allGuides.length} Pemandu Resmi • ${state.master.destinations.length} Destinasi • ${state.master.culinaries.length} Kuliner • ${state.master.hotels.length} Hotel • ${state.master.transports.length} Armada',
                      style: const TextStyle(fontSize: 11, color: Color(0xFFBAE6FD)),
                    ),
                    const Divider(height: 24, color: Colors.white24),
                    const Text(
                      '© Copyright 2026 SumutGO Medan. All Rights Reserved.',
                      style: TextStyle(fontSize: 11, color: Color(0xFFBAE6FD)),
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

  Widget _buildHeroText(int totalGuides) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: SumutColors.lokaleBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: SumutColors.lokale, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '#TemanJalanMedan • $totalGuides Pemandu Wisata Lokal Resmi',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: SumutColors.lokale),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: MediaQuery.of(context).size.width >= 480 ? 36 : 28,
              fontWeight: FontWeight.w800,
              color: SumutColors.ink,
              height: 1.12,
            ),
            children: const [
              TextSpan(text: 'Teman Perjalananmu\n'),
              TextSpan(text: 'yang Setia.', style: TextStyle(color: SumutColors.lokale)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Jelajah sejarah Kesawan, berburu kuliner malam Medan, atau menyusuri keindahan Danau Toba dan Bukit Lawang—Teman SumutGO nggak pernah jalan sendirian. Kami selalu sedia pemandu lokal ramah dan senyum hangat untuk merayakan setiap langkah perjalananmu.',
          style: TextStyle(fontSize: 14, color: SumutColors.muted, height: 1.55),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ElevatedButton(
              onPressed: _scrollToCatalog,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              ),
              child: const Text('Temukan Pemandumu'),
            ),
            OutlinedButton(
              onPressed: () => widget.appState.switchTab(1),
              style: OutlinedButton.styleFrom(
                foregroundColor: SumutColors.lokale,
                backgroundColor: Colors.white,
                side: const BorderSide(color: SumutColors.lokaleBorder),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              ),
              child: const Text('Lihat Peta Basecamp', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroImage(int availCount) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: [
          BoxShadow(
            color: SumutColors.lokale.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Image.asset(
              'assets/img/hero_bg.jpg',
              height: 300,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      SumutColors.lokaleDeep.withValues(alpha: 0.72),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SIAP MENEMANI HARI INI',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: SumutColors.lokale),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Tim Pemandu Wisata Medan siap melayani dengan senyum hangat',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: SumutColors.ink),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: SumutColors.lokale,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$availCount Tersedia',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPanel(
    SumutGoState state,
    List<String> districts,
    int resultCount,
    double avgFiltered,
  ) {
    final specs = state.master.specializations;
    final langs = state.master.languages;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: state.setSearch,
            decoration: const InputDecoration(
              fillColor: Colors.white,
              labelText: 'Cari Nama, Wisata, Kuliner, atau Bahasa',
              hintText: 'Contoh: Horas, Toba, Durian Ucok, Mandarin...',
              prefixIcon: Icon(Icons.search_rounded, size: 18, color: SumutColors.lokale),
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 820 ? 4 : 2;
              final itemW = (c.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: itemW,
                    child: DropdownButtonFormField<String>(
                      initialValue: specs.any((s) => s.name == state.specFilter) ? state.specFilter : 'ALL',
                      isExpanded: true,
                      decoration: const InputDecoration(fillColor: Colors.white, labelText: 'Spesialisasi Tur'),
                      items: [
                        DropdownMenuItem(
                          value: 'ALL',
                          child: Text('Semua (${specs.length})', style: const TextStyle(fontSize: 12)),
                        ),
                        ...specs.map(
                          (s) => DropdownMenuItem(
                            value: s.name,
                            child: Text(s.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                      onChanged: (v) => state.setSpecFilter(v ?? 'ALL'),
                    ),
                  ),
                  SizedBox(
                    width: itemW,
                    child: DropdownButtonFormField<String>(
                      initialValue: state.statusFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(fillColor: Colors.white, labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'ALL', child: Text('Semua Status', style: TextStyle(fontSize: 12))),
                        DropdownMenuItem(value: 'Tersedia', child: Text('Tersedia', style: TextStyle(fontSize: 12))),
                        DropdownMenuItem(value: 'Sedang Bertugas', child: Text('Sedang Bertugas', style: TextStyle(fontSize: 12))),
                        DropdownMenuItem(value: 'Booked', child: Text('Booked', style: TextStyle(fontSize: 12))),
                      ],
                      onChanged: (v) => state.setStatusFilter(v ?? 'ALL'),
                    ),
                  ),
                  SizedBox(
                    width: itemW,
                    child: DropdownButtonFormField<String>(
                      initialValue: langs.any((l) => l.name == state.langFilter) ? state.langFilter : 'ALL',
                      isExpanded: true,
                      decoration: const InputDecoration(fillColor: Colors.white, labelText: 'Bahasa'),
                      items: [
                        DropdownMenuItem(
                          value: 'ALL',
                          child: Text('Semua (${langs.length})', style: const TextStyle(fontSize: 12)),
                        ),
                        ...langs.map(
                          (l) => DropdownMenuItem(
                            value: l.name,
                            child: Text(l.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                      onChanged: (v) => state.setLangFilter(v ?? 'ALL'),
                    ),
                  ),
                  SizedBox(
                    width: itemW,
                    child: DropdownButtonFormField<String>(
                      initialValue: districts.contains(state.districtFilter) ? state.districtFilter : 'ALL',
                      isExpanded: true,
                      decoration: const InputDecoration(fillColor: Colors.white, labelText: 'Kecamatan'),
                      items: [
                        DropdownMenuItem(
                          value: 'ALL',
                          child: Text('Semua (${districts.length})', style: const TextStyle(fontSize: 12)),
                        ),
                        ...districts.map(
                          (d) => DropdownMenuItem(
                            value: d,
                            child: Text(SumutFormatters.formatDistrict(d), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                      onChanged: (v) => state.setDistrictFilter(v ?? 'ALL'),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: SumutColors.lokaleBorder),
          const SizedBox(height: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  const Text('Maks Tarif/Hari:', style: TextStyle(fontSize: 11.5, color: SumutColors.muted)),
                  Text(
                    SumutFormatters.formatIdr(state.maxPrice),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: SumutColors.lokale,
                    ),
                  ),
                ],
              ),
              Slider(
                value: state.maxPrice.toDouble().clamp(
                      state.minGuidePrice.toDouble(),
                      state.maxGuidePrice.toDouble(),
                    ),
                min: state.minGuidePrice.toDouble(),
                max: state.maxGuidePrice.toDouble(),
                divisions: ((state.maxGuidePrice - state.minGuidePrice) ~/ 25000).clamp(1, 50),
                activeColor: SumutColors.lokale,
                onChanged: (v) => state.setMaxPrice(v.round()),
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: DropdownButtonFormField<String>(
                      initialValue: state.sortOrder,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        fillColor: Colors.white,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'id_asc', child: Text('Urut: ID Guide', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12))),
                        DropdownMenuItem(value: 'rating_desc', child: Text('Rating Tertinggi (5.0★)', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12))),
                        DropdownMenuItem(value: 'reviews_desc', child: Text('Ulasan Terbanyak', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12))),
                        DropdownMenuItem(value: 'price_asc', child: Text('Tarif Termurah', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12))),
                        DropdownMenuItem(value: 'price_desc', child: Text('Tarif Tertinggi (VIP)', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12))),
                      ],
                      onChanged: (v) => state.setSortOrder(v ?? 'id_asc'),
                    ),
                  ),
                  Text(
                    'Menampilkan $resultCount pemandu • ${avgFiltered.toStringAsFixed(2)}★',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: SumutColors.ink),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGuestNoticeBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: SumutColors.sand.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 10,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: SumutColors.lokale.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_outline_rounded, size: 16, color: SumutColors.lokale),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Mode Tamu (Guest): Informasi kontak, basecamp, serta detail mitra hotel & armada disamarkan. Masuk atau daftar untuk membuka seluruh detail dan melakukan pemesanan.',
                  style: TextStyle(fontSize: 11.5, color: SumutColors.ink, height: 1.35),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton(
                onPressed: () => showAuthModal(
                  context,
                  widget.appState,
                  initialMode: 'login',
                  notice: 'Masuk untuk membuka seluruh detail kontak, basecamp, mitra wisata, dan fitur pemesanan.',
                ),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8)),
                child: const Text('Masuk', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton(
                onPressed: () => showAuthModal(
                  context,
                  widget.appState,
                  initialMode: 'register',
                  notice: 'Daftar akun wisatawan gratis untuk melihat detail lengkap semua pemandu SumutGO.',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SumutColors.lokale,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: SumutColors.lokaleBorder),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                child: const Text('Daftar Gratis', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGuideCard(TourGuide g) {
    final state = widget.appState;
    return GuideCard(
      guide: g,
      isAuthenticated: state.isAuthenticated,
      isFavorite: state.favorites.contains(g.id),
      isCompared: state.compareList.contains(g.id),
      onToggleFavorite: () => state.toggleFavorite(g.id),
      onToggleCompare: () => state.toggleCompare(g.id),
      onOpenDetail: () => showGuideDetailSheet(context, state, g),
      onBook: () => _handleBookGuide(g),
      onAuthLogin: () => showAuthModal(context, state, initialMode: 'login'),
      onAuthRegister: () => showAuthModal(context, state, initialMode: 'register'),
    );
  }

  Widget _buildTableView(List<TourGuide> list, bool authed) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(SumutColors.lokaleSoft),
          columnSpacing: 18,
          columns: const [
            DataColumn(label: Text('KODE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            DataColumn(label: Text('PEMANDU & AGENSI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            DataColumn(label: Text('SPESIALISASI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            DataColumn(label: Text('RATING', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            DataColumn(label: Text('BAHASA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            DataColumn(label: Text('DESTINASI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            DataColumn(label: Text('HOTEL & ARMADA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            DataColumn(label: Text('TARIF/HARI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            DataColumn(label: Text('AKSI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
          ],
          rows: list.map((g) {
            return DataRow(
              cells: [
                DataCell(Text(g.id, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800, color: SumutColors.lokale, fontSize: 11.5))),
                DataCell(Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    Text(g.agency, style: const TextStyle(fontSize: 10.5, color: SumutColors.muted)),
                  ],
                )),
                DataCell(Text(g.specialization, style: const TextStyle(fontSize: 11.5))),
                DataCell(Text('★ ${g.rating.toStringAsFixed(1)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFFF59E0B)))),
                DataCell(Text(g.languageNames.join(', '), style: const TextStyle(fontSize: 11.5, color: SumutColors.lokale))),
                DataCell(Text(g.destName, style: const TextStyle(fontSize: 11.5))),
                DataCell(
                  authed
                      ? Text('${g.hotelName} • ${g.transportName}', style: const TextStyle(fontSize: 11.5, color: SumutColors.muted))
                      : InkWell(
                          onTap: () => showAuthModal(context, widget.appState, initialMode: 'login'),
                          child: const Text('🔒 Masuk untuk lihat', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: SumutColors.lokale)),
                        ),
                ),
                DataCell(Text(SumutFormatters.formatIdr(g.price), style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800, color: SumutColors.lokale, fontSize: 11.5))),
                DataCell(StatusPill(label: g.status, style: StatusBadgeStyle.forGuideStatus(g.status))),
                DataCell(Row(
                  children: [
                    TextButton(
                      onPressed: () => showGuideDetailSheet(context, widget.appState, g),
                      child: const Text('Detail', style: TextStyle(fontSize: 11.5)),
                    ),
                    ElevatedButton(
                      onPressed: () => _handleBookGuide(g),
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
                      child: const Text('Booking', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                )),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;

  const _StatTile(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: SumutColors.lokale),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: SumutColors.muted),
        ),
      ],
    );
  }
}

class _QuickDestCard extends StatelessWidget {
  final String imagePath;
  final String? imageUrl;
  final String tag;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickDestCard({
    required this.imagePath,
    this.imageUrl,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: SumutColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: imageUrl != null && imageUrl!.isNotEmpty
                    ? Image.network(
                        imageUrl!,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Image.asset(
                          imagePath,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Image.asset(
                        imagePath,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 12, 6, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tag, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: SumutColors.lokale)),
                  const SizedBox(height: 3),
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: SumutColors.ink)),
                  const SizedBox(height: 3),
                  Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: SumutColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewModeBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ViewModeBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? SumutColors.lokale : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : SumutColors.lokale,
          ),
        ),
      ),
    );
  }
}
