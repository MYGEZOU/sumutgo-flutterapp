import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/sumutgo_theme.dart';
import 'blur_gate_box.dart';

class GuideCard extends StatelessWidget {
  final TourGuide guide;
  final bool isAuthenticated;
  final bool isFavorite;
  final bool isCompared;
  final VoidCallback onToggleFavorite;
  final VoidCallback onToggleCompare;
  final VoidCallback onOpenDetail;
  final VoidCallback onBook;
  final VoidCallback onAuthLogin;
  final VoidCallback onAuthRegister;

  const GuideCard({
    super.key,
    required this.guide,
    required this.isAuthenticated,
    required this.isFavorite,
    required this.isCompared,
    required this.onToggleFavorite,
    required this.onToggleCompare,
    required this.onOpenDetail,
    required this.onBook,
    required this.onAuthLogin,
    required this.onAuthRegister,
  });

  @override
  Widget build(BuildContext context) {
    final statusStyle = StatusBadgeStyle.forGuideStatus(guide.status);
    final langs = guide.languageNames.join(', ');
    final distLabel = SumutFormatters.formatDistrict(guide.district);
    final phoneDisplay = SumutFormatters.formatDisplayPhone(guide.phone);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SumutColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: SumutColors.lokale.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top header: code, specialization, fav, status
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: SumutColors.lokaleSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      guide.id,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: SumutColors.lokale,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      guide.specialization,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: SumutColors.muted),
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: onToggleFavorite,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: isFavorite ? SumutColors.roseBg : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isFavorite ? SumutColors.roseBorder : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Icon(
                        isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        size: 13,
                        color: isFavorite ? const Color(0xFFF43F5E) : const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    flex: 0,
                    child: StatusPill(label: guide.status, style: statusStyle, fontSize: 9.5),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                guide.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: SumutColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${guide.agency} • $distLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: SumutColors.muted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '★ ${guide.rating.toStringAsFixed(1)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                  Text(
                    '(${SumutFormatters.formatInt(guide.reviews)})',
                    style: const TextStyle(fontSize: 11.5, color: SumutColors.muted),
                  ),
                  Text(
                    langs,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: SumutColors.lokale,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              const SizedBox(height: 8),
              RichText(
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: const TextStyle(fontSize: 11.5, color: SumutColors.ink),
                  children: [
                    const TextSpan(
                      text: 'Wisata: ',
                      style: TextStyle(fontWeight: FontWeight.w700, color: SumutColors.lokale),
                    ),
                    TextSpan(text: guide.destName),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Blur Gate Protected Section
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: SumutColors.lokaleSoft.withValues(alpha: isAuthenticated ? 0.25 : 0.42),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isAuthenticated ? const Color(0xFFF1F5F9) : SumutColors.lokaleBorder,
                  ),
                ),
                child: BlurGateBox(
                  isUnlocked: isAuthenticated,
                  onLoginTap: onAuthLogin,
                  onRegisterTap: onAuthRegister,
                  compact: true,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoLine('Kuliner:', guide.culinaryName),
                        const SizedBox(height: 3),
                        _infoLine('Mitra:', '${guide.hotelName} • ${guide.transportName}'),
                        const SizedBox(height: 3),
                        _infoLine('Kontak:', '$phoneDisplay • ${guide.address}'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TARIF/HARI',
                    style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: SumutColors.muted),
                  ),
                  Text(
                    SumutFormatters.formatIdr(guide.price),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: SumutColors.lokale,
                    ),
                  ),
                ],
              ),
              Flexible(
                child: Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  alignment: WrapAlignment.end,
                  children: [
                    InkWell(
                      onTap: onToggleCompare,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                        decoration: BoxDecoration(
                          color: isCompared ? SumutColors.lokaleSoft : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isCompared ? SumutColors.lokale : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Text(
                          '${isCompared ? '✓' : '+'} Banding',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isCompared ? SumutColors.lokale : SumutColors.muted,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onOpenDetail,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: SumutColors.lokaleSoft,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: SumutColors.lokaleBorder),
                        ),
                        child: const Text(
                          'Detail',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: SumutColors.lokale,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onBook,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                        decoration: BoxDecoration(
                          color: SumutColors.lokale,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Booking',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoLine(String label, String val) {
    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: const TextStyle(fontSize: 11, color: SumutColors.muted),
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(fontWeight: FontWeight.w700, color: SumutColors.ink),
          ),
          TextSpan(text: val.isEmpty ? '-' : val),
        ],
      ),
    );
  }
}
