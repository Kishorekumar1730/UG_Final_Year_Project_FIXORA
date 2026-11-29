import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'technician_service.dart';
import 'app_localization.dart';

class SettingsProvider extends ChangeNotifier {
  static const String _themeKey = '@fixora_theme_mode';
  static const String _languageKey = '@fixora_language';
  static const String _languageCodeKey = '@fixora_language_code';
  static const String _notifJobKey = '@fixora_notif_job';
  static const String _notifJobAlertsKey = '@fixora_notif_job_alerts';
  static const String _availabilityKey = '@fixora_availability_status';
  static const String _notifPaymentKey = '@fixora_notif_payment';
  static const String _notifAppKey = '@fixora_notif_app';
  static const String _profileImageKey = '@fixora_profile_image_path';

  ThemeMode _themeMode = ThemeMode.dark;
  String _language = 'English';
  String _languageCode = 'en';
  bool _notifJobRequests = true;
  bool _jobRequestAlerts = true;
  bool _availabilityStatus = true;
  bool _notifPaymentUpdates = true;
  bool _notifAppUpdates = true;
  String? _customProfileImagePath;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  String get language => _language;
  String get languageCode => _languageCode;
  bool get notifJobRequests => _notifJobRequests;
  bool get jobRequestAlerts => _jobRequestAlerts;
  bool get availabilityStatus => _availabilityStatus;
  bool get notifPaymentUpdates => _notifPaymentUpdates;
  bool get notifAppUpdates => _notifAppUpdates;
  String? get customProfileImagePath => _customProfileImagePath;

  SettingsProvider() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final themeStr = prefs.getString(_themeKey) ?? 'dark';
    if (themeStr == 'light') {
      _themeMode = ThemeMode.light;
    } else if (themeStr == 'system') {
      _themeMode = ThemeMode.system;
    } else {
      _themeMode = ThemeMode.dark;
    }

    _language = prefs.getString(_languageKey) ?? 'English';
    _languageCode = prefs.getString(_languageCodeKey) ??
        AppLocalization.findCodeByLanguage(_language);
    _notifJobRequests = prefs.getBool(_notifJobKey) ?? true;
    _jobRequestAlerts = prefs.getBool(_notifJobAlertsKey) ?? true;
    _availabilityStatus = prefs.getBool(_availabilityKey) ?? true;
    _notifPaymentUpdates = prefs.getBool(_notifPaymentKey) ?? true;
    _notifAppUpdates = prefs.getBool(_notifAppKey) ?? true;

    final savedImg = prefs.getString(_profileImageKey);
    if (savedImg != null && File(savedImg).existsSync()) {
      _customProfileImagePath = savedImg;
    } else {
      _customProfileImagePath = null;
    }

    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    String val = 'dark';
    if (mode == ThemeMode.light) val = 'light';
    if (mode == ThemeMode.system) val = 'system';
    await prefs.setString(_themeKey, val);
  }

  Future<void> setProfileImage(String? imagePath) async {
    _customProfileImagePath = imagePath;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    if (imagePath != null) {
      await prefs.setString(_profileImageKey, imagePath);
    } else {
      await prefs.remove(_profileImageKey);
    }
  }

  Future<void> setLanguage(String lang, {String? code}) async {
    _language = lang;
    _languageCode = code ?? AppLocalization.findCodeByLanguage(lang);
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, _language);
    await prefs.setString(_languageCodeKey, _languageCode);
  }

  Future<void> setNotifJobRequests(bool val) async {
    _notifJobRequests = val;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifJobKey, val);
  }

  Future<void> setJobRequestAlerts(bool val) async {
    _jobRequestAlerts = val;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifJobAlertsKey, val);
  }

  Future<void> setAvailabilityStatus(bool val) async {
    _availabilityStatus = val;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_availabilityKey, val);

    // Persist to Cloud Firestore technicians collection
    TechnicianService.setAvailabilityStatus(val ? 'AVAILABLE' : 'OFFLINE');
  }

  Future<void> setNotifPaymentUpdates(bool val) async {
    _notifPaymentUpdates = val;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifPaymentKey, val);
  }

  Future<void> setNotifAppUpdates(bool val) async {
    _notifAppUpdates = val;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifAppKey, val);
  }
}
