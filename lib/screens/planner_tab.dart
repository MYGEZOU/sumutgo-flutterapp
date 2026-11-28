import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import '../widgets/auth_modal.dart';
import '../widgets/guide_detail_sheet.dart';

class PlannerTab extends StatelessWidget {
  final SumutGoState appState;

  const PlannerTab({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final guides = appState.guides;
    if (guides.isEmpty) {
      return const Center(child: Text('Memuat data pemandu...'));
    }
    final g = appState.findGuide(appState.planGuideId) ?? guides.first;
    final days = appState.planDays;
    final pax = appState.planPax;
    final hTier = appState.planHotelTier;
    final tMode = appState.planTransportMode;

    final gCost = g.price * days;
    final transRate = tMode == 'hiace'
        ? 1250000
        : tMode == 'bus'
            ? 2600000
            : tMode == 'self'
                ? 0
                : 650000;
    final tCost = transRate * days;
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
              DropdownMenuItem(value: 'self', child: Text('Kendaraan Pribadi', style: TextStyle(fontSize: 12))),
            ],
            onChanged: (v) => appState.updatePlanner(transportMode: v),
          ),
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
                  _BreakdownCard('Armada', tMode == 'self' ? 'Kendaraan Pribadi' : g.transportName, SumutFormatters.formatIdr(tCost)),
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
          child: isWide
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
        ),
      ),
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
