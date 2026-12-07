import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/technician_service.dart';
import 'services/auth_service.dart';
import 'services/job_service.dart';
import 'app.dart';
import 'theme/fixora_colors.dart';

void main() {
  runZonedGuarded(() {
    WidgetsFlutterBinding.ensureInitialized();

    // Dark Automotive-Tech navigation & status bar styling matching FIXORA-main
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: FixoraColors.primaryBackground,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    // Pre-warm in-memory local caches and validate persistent session
    AuthService.isSessionValid();
    TechnicianService.getCurrentSession();
    JobService.getAllJobRequests();
    JobService.getCompletedJobs();

    runApp(const FixoraExpertApp());
  }, (error, stack) {
    if (error.toString().contains('fonts.gstatic.com') ||
        error.toString().contains('google_fonts')) {
      return;
    }
    debugPrint('[FixoraExpertApp] Uncaught error: $error\n$stack');
  });
}
