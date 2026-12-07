import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/colors.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../services/settings_provider.dart';
import '../../services/realtime_sync_service.dart';
import '../../theme/fixora_colors.dart';
import '../home/expert_home_screen.dart';
import '../service_requests/service_requests_screen.dart';
import '../completed_jobs/completed_jobs_screen.dart';
import '../profile/expert_profile_screen.dart';

/// Inherited scope allowing child screens to switch tabs on the active MainShellScreen
class MainShellScope extends InheritedWidget {
  final int currentTabIndex;
  final void Function(int index, {String? jobsSubTab}) switchTab;

  const MainShellScope({
    super.key,
    required this.currentTabIndex,
    required this.switchTab,
    required super.child,
  });

  static MainShellScope? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MainShellScope>();
  }

  @override
  bool updateShouldNotify(MainShellScope oldWidget) {
    return currentTabIndex != oldWidget.currentTabIndex;
  }
}

/// Persistent Main Navigation Shell for FIXORA Expert Authenticated Experience.
///
/// Houses the 5 primary app screens in an IndexedStack with a single,
/// fixed BottomNavBar carrying the animated FIXORA technician motorcycle.
class MainShellScreen extends StatefulWidget {
  final int initialTab;
  final String? initialJobsSubTab;

  const MainShellScreen({
    super.key,
    this.initialTab = 0,
    this.initialJobsSubTab,
  });

  /// Global switch method accessible from any screen/context
  static void switchToTab(BuildContext context, int tabIndex,
      {String? jobsSubTab}) {
    if (jobsSubTab != null) {
      CompletedJobsScreen.selectSubTab(jobsSubTab);
    }
    final scope = MainShellScope.of(context);
    if (scope != null) {
      scope.switchTab(tabIndex, jobsSubTab: jobsSubTab);
      return;
    }
    final routes = ['/home', '/requests', '/jobs', '/profile'];
    if (tabIndex >= 0 && tabIndex < routes.length) {
      Navigator.of(context).pushNamed(routes[tabIndex]);
    }
  }

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _currentTabIndex;

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTab.clamp(0, 3);
    if (widget.initialJobsSubTab != null) {
      CompletedJobsScreen.selectSubTab(widget.initialJobsSubTab!);
    }
    _initRealtimeSync();
  }

  Future<void> _initRealtimeSync() async {
    final sync = ExpertRealtimeSyncService();
    sync.onRealtimeEvent = (event) {
      if (!mounted) return;
      final title = event['title']?.toString() ?? 'FIXORA Update';
      final body = event['body']?.toString() ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: FixoraColors.primaryAccent,
          content: Text(
            body.isNotEmpty ? '$title: $body' : title,
            style: const TextStyle(color: Colors.white),
          ),
          action: SnackBarAction(
            label: 'View',
            textColor: Colors.white,
            onPressed: () => _onTabChanged(1),
          ),
        ),
      );
    };
    sync.onNotificationTap = (_) {
      if (mounted) _onTabChanged(1);
    };
    await sync.registerCurrentFcmToken();
    await sync.connectWebSocket();
  }

  @override
  void dispose() {
    ExpertRealtimeSyncService().disconnect();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant MainShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      setState(() {
        _currentTabIndex = widget.initialTab.clamp(0, 3);
      });
    }
    if (widget.initialJobsSubTab != null &&
        widget.initialJobsSubTab != oldWidget.initialJobsSubTab) {
      CompletedJobsScreen.selectSubTab(widget.initialJobsSubTab!);
    }
  }

  void switchTab(int index, {String? jobsSubTab}) {
    if (jobsSubTab != null) {
      CompletedJobsScreen.selectSubTab(jobsSubTab);
    }
    if (!mounted) return;
    setState(() {
      _currentTabIndex = index.clamp(0, 3);
    });
  }

  void _onTabChanged(int index) {
    if (_currentTabIndex == index) return;
    setState(() {
      _currentTabIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final settings = Provider.of<SettingsProvider>(context);

    return MainShellScope(
      currentTabIndex: _currentTabIndex,
      switchTab: switchTab,
      child: PopScope(
        canPop: _currentTabIndex == 0,
        onPopInvoked: (didPop) {
          if (didPop) return;
          if (_currentTabIndex != 0) {
            setState(() {
              _currentTabIndex = 0;
            });
          }
        },
        child: Scaffold(
          backgroundColor: colors.background,
          resizeToAvoidBottomInset: false,
          body: IndexedStack(
            key: ValueKey('main_shell_stack_${settings.languageCode}'),
            index: _currentTabIndex,
            children: const [
              ExpertHomeScreen(showBottomNav: false),
              ServiceRequestsScreen(showBottomNav: false),
              CompletedJobsScreen(showBottomNav: false),
              ExpertProfileScreen(showBottomNav: false),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding:
                  const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 8.0),
              child: BottomNavBar(
                key: ValueKey('main_bottom_nav_${settings.languageCode}'),
                currentTabIndex: _currentTabIndex,
                onTabSelected: _onTabChanged,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
