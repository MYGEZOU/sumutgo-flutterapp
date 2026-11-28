import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import '../widgets/analytics_charts.dart';

class AnalyticsTab extends StatelessWidget {
  final SumutGoState appState;

  const AnalyticsTab({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final master = appState.master;
    final ecoTab = appState.ecoTab;
    final isWide = MediaQuery.of(context).size.width >= 900;

    final counts = <String, int>{};
    for (final g in appState.guides) {
      final k = ecoTab == 'culinaries'
          ? g.culinaryCode
          : ecoTab == 'hotels'
              ? g.hotelCode
              : ecoTab == 'transports'
                  ? g.transportCode
                  : g.destCode;
      if (k.isNotEmpty) {
        counts[k] = (counts[k] ?? 0) + 1;
      }
    }

    final categoryLabel = ecoTab == 'culinaries'
        ? 'Kuliner Pilihan'
        : ecoTab == 'hotels'
            ? 'Hotel Mitra'
            : ecoTab == 'transports'
                ? 'Armada Transportasi'
                : 'Destinasi Wisata';

    final items = ecoTab == 'culinaries'
        ? master.culinaries
        : ecoTab == 'hotels'
            ? master.hotels
            : ecoTab == 'transports'
                ? master.transports
                : master.destinations;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 28 : 14, vertical: 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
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
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Direktori Destinasi & Mitra Perjalanan',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: SumutColors.ink),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Pilih destinasi, kuliner, hotel, atau armada untuk melihat pemandu yang melayaninya.',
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
                              _EcoTabPill('Wisata (${master.destinations.length})', 'destinations', ecoTab == 'destinations', appState.setEcoTab),
                              _EcoTabPill('Kuliner (${master.culinaries.length})', 'culinaries', ecoTab == 'culinaries', appState.setEcoTab),
                              _EcoTabPill('Hotel (${master.hotels.length})', 'hotels', ecoTab == 'hotels', appState.setEcoTab),
                              _EcoTabPill('Transportasi (${master.transports.length})', 'transports', ecoTab == 'transports', appState.setEcoTab),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24, color: Color(0xFFF1F5F9)),
                    if (MediaQuery.of(context).size.width < 600)
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, i) {
                          final item = items[i];
                          final count = counts[item.code] ?? 0;
                          return _EcoItemCard(
                            categoryLabel: categoryLabel,
                            name: item.name,
                            count: count,
                            onTap: () => appState.filterByQuickSearch(item.code),
                          );
                        },
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: MediaQuery.of(context).size.width >= 1024 ? 4 : 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.75,
                        ),
                        itemCount: items.length,
                        itemBuilder: (ctx, i) {
                          final item = items[i];
                          final count = counts[item.code] ?? 0;
                          return _EcoItemCard(
                            categoryLabel: categoryLabel,
                            name: item.name,
                            count: count,
                            onTap: () => appState.filterByQuickSearch(item.code),
                          );
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              AnalyticsChartsGrid(
                guides: appState.guides,
                totalLanguages: master.languages.length,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EcoItemCard extends StatelessWidget {
  final String categoryLabel;
  final String name;
  final int count;
  final VoidCallback onTap;

  const _EcoItemCard({
    required this.categoryLabel,
    required this.name,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                        categoryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: SumutColors.lokale),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('$count Pemandu', style: const TextStyle(fontSize: 11, color: SumutColors.muted)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: SumutColors.ink),
              ),
            ],
          ),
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
              child: const Text('Lihat Pemandu Terkait', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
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
