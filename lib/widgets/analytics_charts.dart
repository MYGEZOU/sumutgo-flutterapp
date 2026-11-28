import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/sumutgo_theme.dart';

class AnalyticsChartsGrid extends StatelessWidget {
  final List<TourGuide> guides;
  final int totalLanguages;

  const AnalyticsChartsGrid({
    super.key,
    required this.guides,
    required this.totalLanguages,
  });

  @override
  Widget build(BuildContext context) {
    final specCounts = <String, int>{};
    final specSums = <String, int>{};
    final langCounts = <String, int>{};
    final statusCounts = <String, int>{
      'Tersedia': 0,
      'Sedang Bertugas': 0,
      'Booked': 0,
    };

    for (final g in guides) {
      specCounts[g.specialization] = (specCounts[g.specialization] ?? 0) + 1;
      specSums[g.specialization] = (specSums[g.specialization] ?? 0) + g.price;
      statusCounts[g.status] = (statusCounts[g.status] ?? 0) + 1;
      for (final l in g.languageNames) {
        langCounts[l] = (langCounts[l] ?? 0) + 1;
      }
    }

    final specAvg = specCounts.entries.map((e) {
      final avgThousands = ((specSums[e.key] ?? 0) / e.value / 1000.0).round();
      return MapEntry(e.key.split('&').first.trim(), avgThousands);
    }).toList();

    final sortedLangs = langCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final cards = [
          _ChartCard(
            title: 'Rata-Rata Tarif Minat Wisata (Ribu Rp)',
            child: _VerticalBarChart(entries: specAvg),
          ),
          _ChartCard(
            title: 'Bahasa yang Dikuasai ($totalLanguages Bahasa)',
            child: _HorizontalBarChart(entries: sortedLangs.take(8).toList()),
          ),
          _ChartCard(
            title: 'Ketersediaan Pemandu Saat Ini',
            child: _DonutStatusChart(statusCounts: statusCounts),
          ),
        ];

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                Expanded(child: cards[i]),
                if (i < cards.length - 1) const SizedBox(width: 16),
              ],
            ],
          );
        }

        return Column(
          children: [
            for (int i = 0; i < cards.length; i++) ...[
              cards[i],
              if (i < cards.length - 1) const SizedBox(height: 14),
            ],
          ],
        );
      },
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _ChartCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: SumutColors.lokale,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(height: 220, child: child),
        ],
      ),
    );
  }
}

class _VerticalBarChart extends StatelessWidget {
  final List<MapEntry<String, int>> entries;

  const _VerticalBarChart({required this.entries});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Center(child: Text('Belum ada data', style: TextStyle(fontSize: 12)));
    }
    final maxVal = entries.map((e) => e.value).reduce(math.max).clamp(1, 999999);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: entries.map((e) {
        final ratio = e.value / maxVal;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '${e.value}',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: SumutColors.lokaleDeep,
                  ),
                ),
                const SizedBox(height: 4),
                Flexible(
                  child: FractionallySizedBox(
                    heightFactor: ratio.clamp(0.12, 1.0),
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: SumutColors.lokale,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  e.key,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, color: SumutColors.muted),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _HorizontalBarChart extends StatelessWidget {
  final List<MapEntry<String, int>> entries;

  const _HorizontalBarChart({required this.entries});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Center(child: Text('Belum ada data', style: TextStyle(fontSize: 12)));
    }
    final maxVal = entries.map((e) => e.value).reduce(math.max).clamp(1, 999999);
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final e = entries[index];
        final ratio = (e.value / maxVal).clamp(0.05, 1.0);
        return Row(
          children: [
            SizedBox(
              width: 90,
              child: Text(
                e.key,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: SumutColors.ink, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 12,
                  backgroundColor: SumutColors.lokaleSoft,
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF389EC0)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 28,
              child: Text(
                '${e.value}',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: SumutColors.lokale,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DonutStatusChart extends StatelessWidget {
  final Map<String, int> statusCounts;

  const _DonutStatusChart({required this.statusCounts});

  @override
  Widget build(BuildContext context) {
    final avail = statusCounts['Tersedia'] ?? 0;
    final duty = statusCounts['Sedang Bertugas'] ?? 0;
    final booked = statusCounts['Booked'] ?? 0;
    final total = (avail + duty + booked).clamp(1, 999999);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 140,
          height: 140,
          child: CustomPaint(
            painter: _DonutPainter(
              values: [avail.toDouble(), duty.toDouble(), booked.toDouble()],
              colors: const [SumutColors.lokale, Color(0xFFF59E0B), Color(0xFFE11D48)],
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$total',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: SumutColors.ink,
                    ),
                  ),
                  const Text(
                    'Pemandu',
                    style: TextStyle(fontSize: 10, color: SumutColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            _LegendDot(color: SumutColors.lokale, label: 'Tersedia ($avail)'),
            _LegendDot(color: const Color(0xFFF59E0B), label: 'Bertugas ($duty)'),
            _LegendDot(color: const Color(0xFFE11D48), label: 'Booked ($booked)'),
          ],
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11, color: SumutColors.ink, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;

  const _DonutPainter({required this.values, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;

    final rect = Offset.zero & size;
    const strokeWidth = 22.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    var startAngle = -math.pi / 2;
    for (int i = 0; i < values.length; i++) {
      final sweep = (values[i] / total) * 2 * math.pi;
      if (sweep <= 0) continue;
      paint.color = colors[i];
      canvas.drawArc(
        rect.deflate(strokeWidth / 2),
        startAngle,
        sweep,
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => true;
}
