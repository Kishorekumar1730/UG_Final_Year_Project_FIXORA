import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/technician_service.dart';
import 'services/auth_service.dart';
import 'services/job_service.dart';
import 'app.dart';
import 'core/constants/colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Dark navigation & status bar styling matching brand palette
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.deepBackground,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Pre-warm in-memory local caches and validate persistent session
  AuthService.isSessionValid();
  TechnicianService.getCurrentSession();
  JobService.getAllJobRequests();
  JobService.getCompletedJobs();

  runApp(const FixoraExpertApp());
}
