import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../services/auth_service.dart';

/// FIXORA Fullscreen Video Splash Screen
///
/// Features:
/// 1. Plays the FIXORA branding video (assets/videos/fixora_video.mp4) fullscreen
///    maintaining original aspect ratio without stretching or distortion.
/// 2. Plays automatically once without looping.
/// 3. No static logo, text, or progress bars are shown before or during the video.
/// 4. Once the video finishes playing completely, automatically navigates
///    directly to the FIXORA Expert Home screen (/home or /customer_home).
/// 5. Properly handles lifecycle, controller disposal, and prevents duplicate navigation.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with WidgetsBindingObserver {
  VideoPlayerController? _videoController;
  bool _isInitialized = false;
  bool _isNavigated = false;
  late final Future<bool> _authCheckFuture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authCheckFuture = AuthService.isSessionValid();
    _initVideoPlayer();
  }

  Future<void> _initVideoPlayer() async {
    try {
      final controller =
          VideoPlayerController.asset('assets/videos/fixora_video.mp4');
      _videoController = controller;

      await controller.initialize();
      if (!mounted || _isNavigated) {
        controller.dispose();
        return;
      }

      setState(() {
        _isInitialized = true;
      });

      controller.setLooping(false);
      controller.addListener(_videoListener);
      await controller.play();
    } catch (e) {
      debugPrint('[SplashScreen] Video playback fallback: $e');
      _navigateNext();
    }
  }

  void _videoListener() {
    if (!mounted || _isNavigated || _videoController == null) return;

    final controller = _videoController!;
    final position = controller.value.position;
    final duration = controller.value.duration;

    // Navigate only after the complete video has finished playing
    if (duration > Duration.zero &&
        (controller.value.isCompleted || position >= duration)) {
      _navigateNext();
    }
  }

  Future<void> _navigateNext() async {
    if (_isNavigated || !mounted) return;
    _isNavigated = true;

    _videoController?.removeListener(_videoListener);
    _videoController?.pause();

    // Verify background session status
    final isValid = await _authCheckFuture;
    if (!mounted) return;

    final session = AuthService.currentSession;
    final role = session?.role;

    // Navigate to respective Home Screen; defaults to FIXORA Expert Home screen (/home)
    final targetRoute =
        (isValid && role == 'customer') ? '/customer_home' : '/home';
    debugPrint('[SplashScreen] Video completed. Navigating to $targetRoute.');
    Navigator.of(context).pushReplacementNamed(targetRoute);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isInitialized || _videoController == null) return;

    if (state == AppLifecycleState.paused) {
      _videoController?.pause();
    } else if (state == AppLifecycleState.resumed && !_isNavigated) {
      _videoController?.play();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _videoController?.removeListener(_videoListener);
    _videoController?.dispose();
    _videoController = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFF0F1E22), // Matches video background perfectly
      body: SizedBox.expand(
        child: _isInitialized && _videoController != null
            ? FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoController!.value.size.width > 0
                      ? _videoController!.value.size.width
                      : 1080,
                  height: _videoController!.value.size.height > 0
                      ? _videoController!.value.size.height
                      : 1920,
                  child: VideoPlayer(_videoController!),
                ),
              )
            : const SizedBox
                .expand(), // Clean dark background while initializing - zero static logo or loading bar
      ),
    );
  }
}
