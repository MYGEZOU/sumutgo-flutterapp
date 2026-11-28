import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import 'auth_modal.dart';
import 'blur_gate_box.dart';
import 'guide_detail_sheet.dart';

Future<void> showCompareSheet(BuildContext context, SumutGoState appState) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _CompareSheet(appState: appState),
  );
}

class _CompareSheet extends StatelessWidget {
  final SumutGoState appState;

  const _CompareSheet({required this.appState});

  @override
  Widget build(BuildContext context) {
    final items = appState.compareList
        .map((id) => appState.findGuide(id))
        .whereType<TourGuide>()
        .toList();
    final authed = appState.isAuthenticated;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Bandingkan Pemandu',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: SumutColors.ink),
                ),
              ),
              TextButton(
                onPressed: () {
                  appState.clearCompare();
                  Navigator.of(context).pop();
                },
                child: const Text('Kosongkan', style: TextStyle(fontSize: 12, color: SumutColors.muted)),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                style: IconButton.styleFrom(backgroundColor: SumutColors.lokaleSoft, foregroundColor: SumutColors.lokale),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
          const Divider(height: 16, color: Color(0xFFF1F5F9)),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'Tekan tombol + Banding pada kartu pemandu untuk membandingkan hingga 3 pemandu.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: SumutColors.muted),
              ),
            )
          else
            SizedBox(
              height: 410,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (ctx, i) {
                  final g = items[i];
                  return Container(
                    width: 265,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: SumutColors.lokaleSoft.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: SumutColors.lokaleBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      g.id,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontWeight: FontWeight.w800,
                                        color: SumutColors.lokale,
                                      ),
                                    ),
                                    StatusPill(
                                      label: g.status,
                                      style: StatusBadgeStyle.forGuideStatus(g.status),
                                      fontSize: 9.5,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  g.name,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: SumutColors.ink),
                                ),
                                Text(g.specialization, style: const TextStyle(fontSize: 11.5, color: SumutColors.muted)),
                                const SizedBox(height: 8),
                                Text(
                                  'Rating: ★ ${g.rating.toStringAsFixed(1)} (${g.reviews})',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFF59E0B)),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Tarif: ${SumutFormatters.formatIdr(g.price)}/hari',
                                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.lokale),
                                ),
                                const SizedBox(height: 3),
                                Text('Bahasa: ${g.languageNames.join(', ')}', style: const TextStyle(fontSize: 11.5)),
                                const SizedBox(height: 3),
                                Text('Wisata: ${g.destName}', style: const TextStyle(fontSize: 11.5)),
                                const SizedBox(height: 8),
                                BlurGateBox(
                                  isUnlocked: authed,
                                  compact: true,
                                  title: 'Masuk untuk lihat mitra & kontak',
                                  onLoginTap: () {
                                    Navigator.of(context).pop();
                                    showAuthModal(context, appState, initialMode: 'login');
                                  },
                                  onRegisterTap: () {
                                    Navigator.of(context).pop();
                                    showAuthModal(context, appState, initialMode: 'register');
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Kuliner: ${g.culinaryName}', style: const TextStyle(fontSize: 11)),
                                        Text('Hotel: ${g.hotelName}', style: const TextStyle(fontSize: 11)),
                                        Text('Armada: ${g.transportName}', style: const TextStyle(fontSize: 11)),
                                        Text(
                                          'Kontak: ${SumutFormatters.formatDisplayPhone(g.phone)}',
                                          style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                              showGuideDetailSheet(context, appState, g);
                            },
                            child: const Text('Lihat Detail & Booking', style: TextStyle(fontSize: 11.5)),
                          ),
                        ),
                      ],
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
