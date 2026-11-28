import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/sumutgo_theme.dart';

void showSumutToast(
  BuildContext context,
  String message, {
  String tone = 'success',
}) {
  Color bg;
  Color border;
  Color text;
  Color dot;
  if (tone == 'error') {
    bg = SumutColors.roseBg;
    border = SumutColors.roseBorder;
    text = SumutColors.roseText;
    dot = const Color(0xFFF43F5E);
  } else if (tone == 'info') {
    bg = Colors.white;
    border = SumutColors.lokaleBorder;
    text = SumutColors.ink;
    dot = SumutColors.lokale;
  } else {
    bg = SumutColors.emeraldBg;
    border = SumutColors.emeraldBorder;
    text = SumutColors.emeraldText;
    dot = const Color(0xFF10B981);
  }

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        duration: const Duration(seconds: 3),
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: SumutColors.ink.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: text,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
}

class StatusPill extends StatelessWidget {
  final String label;
  final StatusBadgeStyle style;
  final double fontSize;

  const StatusPill({
    super.key,
    required this.label,
    required this.style,
    this.fontSize = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.border),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: style.text,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Blurs sensitive child content when [isUnlocked] is false and displays
/// a crisp overlay card prompting the guest user to sign in or register.
class BlurGateBox extends StatelessWidget {
  final bool isUnlocked;
  final Widget child;
  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;
  final bool compact;
  final String title;
  final String? subtitle;

  const BlurGateBox({
    super.key,
    required this.isUnlocked,
    required this.child,
    required this.onLoginTap,
    required this.onRegisterTap,
    this.compact = true,
    this.title = 'Login untuk lihat detail & kontak',
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    if (isUnlocked) {
      return child;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(compact ? 16 : 22),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: compact ? 88 : 0),
        child: Stack(
          alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
              child: Opacity(opacity: 0.55, child: child),
            ),
          ),
          Positioned.fill(
            child: Container(
              color: Colors.white.withValues(alpha: 0.62),
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 16,
                vertical: compact ? 8 : 16,
              ),
              child: Center(
                child: compact
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.lock_outline_rounded,
                                  size: 13, color: SumutColors.lokale),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: SumutColors.lokaleDeep,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _MiniAuthButton(
                                label: 'Masuk',
                                filled: true,
                                onTap: onLoginTap,
                              ),
                              const SizedBox(width: 6),
                              _MiniAuthButton(
                                label: 'Daftar',
                                filled: false,
                                onTap: onRegisterTap,
                              ),
                            ],
                          ),
                        ],
                      )
                    : Container(
                        constraints: const BoxConstraints(maxWidth: 330),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: SumutColors.lokaleBorder),
                          boxShadow: [
                            BoxShadow(
                              color: SumutColors.ink.withValues(alpha: 0.1),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: SumutColors.lokaleSoft,
                                shape: BoxShape.circle,
                                border: Border.all(color: SumutColors.lokaleBorder),
                              ),
                              child: const Icon(Icons.lock_outline_rounded,
                                  size: 20, color: SumutColors.lokale),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: SumutColors.ink,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 5),
                              Text(
                                subtitle!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: SumutColors.muted,
                                  height: 1.4,
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ElevatedButton(
                                  onPressed: onLoginTap,
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 10),
                                  ),
                                  child: const Text('Masuk', style: TextStyle(fontSize: 12)),
                                ),
                                OutlinedButton(
                                  onPressed: onRegisterTap,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: SumutColors.lokale,
                                    side: const BorderSide(color: SumutColors.lokaleBorder),
                                    backgroundColor: SumutColors.lokaleSoft,
                                    shape: const StadiumBorder(),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 18, vertical: 10),
                                  ),
                                  child: const Text(
                                    'Daftar Gratis',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class _MiniAuthButton extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _MiniAuthButton({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
        decoration: BoxDecoration(
          color: filled ? SumutColors.lokale : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: filled ? SumutColors.lokale : SumutColors.lokaleBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: filled ? Colors.white : SumutColors.lokale,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
