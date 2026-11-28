import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Color tokens and typography helpers matching the SumutGO web design.
class SumutColors {
  static const Color lokale = Color(0xFF07779D);
  static const Color lokaleDark = Color(0xFF055B78);
  static const Color lokaleDeep = Color(0xFF044257);
  static const Color lokaleSoft = Color(0xFFEBF5F9);
  static const Color lokaleBorder = Color(0xFFD0E6EF);
  static const Color sand = Color(0xFFF6F2EB);
  static const Color ink = Color(0xFF14242B);
  static const Color muted = Color(0xFF5B6E77);
  static const Color cardBorder = Color(0xFFE2EEF3);

  static const Color emeraldBg = Color(0xFFECFDF5);
  static const Color emeraldText = Color(0xFF047857);
  static const Color emeraldBorder = Color(0xFFA7F3D0);

  static const Color amberBg = Color(0xFFFFFBEB);
  static const Color amberText = Color(0xFFB45309);
  static const Color amberBorder = Color(0xFFFDE68A);

  static const Color roseBg = Color(0xFFFFF1F2);
  static const Color roseText = Color(0xFFBE123C);
  static const Color roseBorder = Color(0xFFFECDD3);

  static const Color indigoBg = Color(0xFFEEF2FF);
  static const Color indigoText = Color(0xFF4338CA);
  static const Color indigoBorder = Color(0xFFC7D2FE);

  static const Color skyBg = Color(0xFFF0F9FF);
  static const Color skyText = Color(0xFF0369A1);
  static const Color skyBorder = Color(0xFFBAE6FD);
}

ThemeData buildSumutGoTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: SumutColors.lokale,
      primary: SumutColors.lokale,
      onPrimary: Colors.white,
      secondary: SumutColors.lokaleDark,
      surface: Colors.white,
      onSurface: SumutColors.ink,
    ),
    scaffoldBackgroundColor: Colors.white,
  );

  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: SumutColors.ink,
      elevation: 0,
      scrolledUnderElevation: 1,
      surfaceTintColor: Colors.white,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: SumutColors.cardBorder),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SumutColors.lokaleSoft.withValues(alpha: 0.45),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SumutColors.lokaleBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SumutColors.lokaleBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SumutColors.lokale, width: 1.5),
      ),
      hintStyle: const TextStyle(fontSize: 12, color: SumutColors.muted),
      labelStyle: const TextStyle(fontSize: 12, color: SumutColors.muted),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: SumutColors.lokale,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    ),
  );
}

class SumutFormatters {
  static final NumberFormat _idrFormat = NumberFormat('#,##0', 'id_ID');

  static String formatIdr(num value) {
    return 'Rp ${_idrFormat.format(value.round())}';
  }

  static String formatInt(num value) {
    return _idrFormat.format(value.round());
  }

  static String formatDistrict(String? district) {
    final val = (district ?? 'Kota Medan').trim();
    if (val.isEmpty) return 'Kota Medan';
    return val.startsWith('Medan ') ? 'Kec. $val' : val;
  }

  static String toPhoneDigits(String? raw) {
    var digits = (raw ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('0062')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    } else if (digits.startsWith('8')) {
      digits = '62$digits';
    }
    return digits;
  }

  static bool isValidPhone(String normalized) {
    return RegExp(r'^[1-9][0-9]{8,14}$').hasMatch(normalized);
  }

  static String formatDisplayPhone(String? raw) {
    final digits = toPhoneDigits(raw);
    return digits.isEmpty ? '-' : '+$digits';
  }

  static String todayYmd() {
    final now = DateTime.now();
    return toYmd(now);
  }

  static String toYmd(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? parseYmd(String? ymd) {
    if (ymd == null || ymd.isEmpty) return null;
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(ymd.trim());
    if (m == null) return null;
    return DateTime(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    );
  }

  static String addDaysYmd(String ymd, int deltaDays) {
    final dt = parseYmd(ymd) ?? DateTime.now();
    return toYmd(dt.add(Duration(days: deltaDays)));
  }

  static int diffDaysYmd(String startYmd, String endYmd) {
    final s = parseYmd(startYmd);
    final e = parseYmd(endYmd);
    if (s == null || e == null) return -1;
    return e.difference(s).inDays;
  }

  static String formatDateId(String? ymd) {
    final dt = parseYmd(ymd);
    if (dt == null) return ymd ?? '-';
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dayName = days[dt.weekday - 1];
    final monthName = months[dt.month - 1];
    final dd = dt.day.toString().padLeft(2, '0');
    return '$dayName, $dd $monthName ${dt.year}';
  }

  static double haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLon = (lon2 - lon1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }
}

class StatusBadgeStyle {
  final Color bg;
  final Color text;
  final Color border;

  const StatusBadgeStyle({
    required this.bg,
    required this.text,
    required this.border,
  });

  static StatusBadgeStyle forGuideStatus(String status) {
    switch (status) {
      case 'Tersedia':
        return const StatusBadgeStyle(
          bg: SumutColors.emeraldBg,
          text: SumutColors.emeraldText,
          border: SumutColors.emeraldBorder,
        );
      case 'Sedang Bertugas':
        return const StatusBadgeStyle(
          bg: SumutColors.amberBg,
          text: SumutColors.amberText,
          border: SumutColors.amberBorder,
        );
      default:
        return const StatusBadgeStyle(
          bg: SumutColors.roseBg,
          text: SumutColors.roseText,
          border: SumutColors.roseBorder,
        );
    }
  }

  static StatusBadgeStyle forBookingStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const StatusBadgeStyle(
          bg: SumutColors.amberBg,
          text: SumutColors.amberText,
          border: SumutColors.amberBorder,
        );
      case 'confirmed':
        return const StatusBadgeStyle(
          bg: SumutColors.skyBg,
          text: SumutColors.skyText,
          border: SumutColors.skyBorder,
        );
      case 'ongoing':
        return const StatusBadgeStyle(
          bg: SumutColors.indigoBg,
          text: SumutColors.indigoText,
          border: SumutColors.indigoBorder,
        );
      case 'completed':
        return const StatusBadgeStyle(
          bg: SumutColors.emeraldBg,
          text: SumutColors.emeraldText,
          border: SumutColors.emeraldBorder,
        );
      case 'cancelled':
        return const StatusBadgeStyle(
          bg: SumutColors.roseBg,
          text: SumutColors.roseText,
          border: SumutColors.roseBorder,
        );
      default:
        return const StatusBadgeStyle(
          bg: Color(0xFFF1F5F9),
          text: SumutColors.ink,
          border: Color(0xFFE2E8F0),
        );
    }
  }
}
