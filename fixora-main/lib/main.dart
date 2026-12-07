import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_state.dart';
import 'screens/splash_screen.dart';
import 'theme/fixora_theme.dart';
import 'utils/globals.dart';

void main() {
  runZonedGuarded(() {
    WidgetsFlutterBinding.ensureInitialized();
    runApp(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const FixoraApp(),
      ),
    );
  }, (error, stack) {
    if (error.toString().contains('fonts.gstatic.com') ||
        error.toString().contains('google_fonts')) {
      return;
    }
    debugPrint('[FixoraApp] Uncaught error: $error\n$stack');
  });
}

class FixoraApp extends StatelessWidget {
  const FixoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Fixora',
      debugShowCheckedModeBanner: false,
      theme: FixoraTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
