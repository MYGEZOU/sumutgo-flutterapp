import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sumutgo/main.dart';
import 'package:sumutgo/state/app_state.dart';
import 'package:sumutgo/theme/sumutgo_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SumutFormatters formats IDR, phone normalization, and haversine distance', () {
    expect(SumutFormatters.formatIdr(550000), 'Rp 550.000');
    expect(SumutFormatters.toPhoneDigits('0812-3456-7890'), '6281234567890');
    expect(SumutFormatters.toPhoneDigits('+62 812 6011 4501'), '6281260114501');
    expect(SumutFormatters.isValidPhone('6281234567890'), isTrue);
    expect(SumutFormatters.diffDaysYmd('2026-12-01', '2026-12-03'), 2);
    expect(SumutFormatters.addDaysYmd('2026-12-01', 2), '2026-12-03');
    final km = SumutFormatters.haversineKm(3.5612, 98.6564, 3.5891, 98.6782);
    expect(km, greaterThan(3.0));
    expect(km, lessThan(5.0));
  });

  testWidgets('SumutGO renders cleanly in Android 360x800 portrait across tabs', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final state = SumutGoState();
    await tester.runAsync(() => state.init(skipNetworkSync: true));

    await tester.pumpWidget(SumutGoApp(appState: state));
    await tester.pumpAndSettle();

    expect(find.text('Favorit Teman Jalan'), findsOneWidget);
    expect(find.text('Temukan Pemandumu'), findsOneWidget);
    expect(state.guides.length, 150);

    // Open Detail sheet in portrait 360x800 to ensure zero overflow
    await tester.ensureVisible(find.text('Detail').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detail').first);
    await tester.pumpAndSettle();
    expect(find.text('Detail Lengkap Pemandu Terkunci'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pumpAndSettle();

    // Switch to Planner and Analytics tabs in portrait
    state.switchTab(2);
    await tester.pumpAndSettle();
    expect(find.text('Kalkulator Trip & Itinerary'), findsOneWidget);

    state.switchTab(3);
    await tester.pumpAndSettle();
    expect(find.text('Direktori Destinasi & Mitra Perjalanan'), findsOneWidget);
  });
}
