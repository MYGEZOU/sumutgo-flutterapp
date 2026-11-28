import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_shell.dart';
import 'state/app_state.dart';
import 'theme/sumutgo_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
  final state = SumutGoState()..init();
  runApp(SumutGoApp(appState: state));
}

class SumutGoApp extends StatelessWidget {
  final SumutGoState appState;

  const SumutGoApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'SumutGO — Pemandu Wisata Medan & Sumatera Utara',
          debugShowCheckedModeBanner: false,
          theme: buildSumutGoTheme(),
          home: appState.isInitialized
              ? HomeShell(appState: appState)
              : const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(color: SumutColors.lokale),
                  ),
                ),
        );
      },
    );
  }
}
