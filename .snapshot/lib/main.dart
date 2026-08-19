import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'firebase_options.dart';
import 'services/firestore_service.dart';
import 'services/ad_service.dart';
import 'main_overlay.dart';

const _appChannel = MethodChannel('com.example.bubbly/app');

final adService = AdService();
final navigatorKey = GlobalKey<NavigatorState>();

// Entry point for the flutter_overlay_window overlay service.
@pragma('vm:entry-point')
void overlayMain() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseReady = false;
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    firebaseReady = true;
  } catch (_) {}

  int sharesBeforeRewarded = 4;
  int adPauseMinutes = 20;
  if (firebaseReady) {
    try {
      final config = await FirestoreService().fetchAdConfig();
      sharesBeforeRewarded = config['shares_before_rewarded']!;
      adPauseMinutes = config['ad_pause_minutes']!;
    } catch (_) {}
  }

  await AdService().initialize(
    sharesBeforeRewarded: sharesBeforeRewarded,
    pauseMinutes: adPauseMinutes,
  );

  runApp(const OverlayApp());
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseReady = false;
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    firebaseReady = true;
  } catch (_) {}

  int sharesBeforeRewarded = 4;
  int adPauseMinutes = 20;
  if (firebaseReady) {
    try {
      final config = await FirestoreService().fetchAdConfig();
      sharesBeforeRewarded = config['shares_before_rewarded']!;
      adPauseMinutes = config['ad_pause_minutes']!;
    } catch (_) {}
  }

  await adService.initialize(
    sharesBeforeRewarded: sharesBeforeRewarded,
    pauseMinutes: adPauseMinutes,
  );

  runApp(const BubblyApp());
}

class BubblyApp extends StatelessWidget {
  const BubblyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Bubbly',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00897B),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const _PermissionGate(),
    );
  }
}

class _PermissionGate extends StatefulWidget {
  const _PermissionGate();

  @override
  State<_PermissionGate> createState() => _PermissionGateState();
}

class _PermissionGateState extends State<_PermissionGate>
    with WidgetsBindingObserver {
  bool _checking = true;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Only re-check when returning from the system permission screen,
    // not when coming back from background after overlay is already running.
    if (state == AppLifecycleState.resumed && !_running) _check();
  }

  Future<void> _check() async {
    setState(() => _checking = true);
    final granted = await FlutterOverlayWindow.isPermissionGranted();
    if (!mounted) return;
    if (granted) {
      await _launch();
    } else {
      setState(() => _checking = false);
    }
  }

  Future<void> _launch() async {
    // Capture before async gap to avoid BuildContext-across-await lint.
    // WindowManager uses physical pixels; convert 80dp to px for the device.
    final bubblePx = (80 * MediaQuery.of(context).devicePixelRatio).round();
    final active = await FlutterOverlayWindow.isActive();
    if (!active) {
      await FlutterOverlayWindow.showOverlay(
        enableDrag: true,
        height: bubblePx,
        width: bubblePx,
        alignment: OverlayAlignment.center,
        flag: OverlayFlag.defaultFlag,
        overlayTitle: 'Bubbly',
        overlayContent: 'Tap the B to create',
        visibility: NotificationVisibility.visibilityPublic,
        positionGravity: PositionGravity.none,
      );
    }
    if (!mounted) return;
    setState(() { _running = true; _checking = false; });
    // Move to background without destroying the activity (avoids restart loop).
    await _appChannel.invokeMethod('moveToBackground');
  }

  Future<void> _requestPermission() async {
    await FlutterOverlayWindow.requestPermission();
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        backgroundColor: Color(0xFF0D1B1E),
        body: Center(child: CircularProgressIndicator(color: Colors.teal)),
      );
    }

    if (_running) {
      return Scaffold(
        backgroundColor: const Color(0xFF0D1B1E),
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('B',
                    style: TextStyle(
                        color: Color(0xFF26A69A),
                        fontSize: 80,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                const Text('Bubbly is running!',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Look for the teal B bubble. You can drag it anywhere.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 14)),
                const SizedBox(height: 32),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00897B),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () =>
                      _appChannel.invokeMethod('moveToBackground'),
                  child: const Text('Go to Home Screen',
                      style: TextStyle(color: Colors.white, fontSize: 15)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B1E),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('B',
                  style: TextStyle(
                      color: Color(0xFF26A69A),
                      fontSize: 80,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Text('Bubbly',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Bubbly needs permission to float over other apps so you can create images without leaving your current app.',
                textAlign: TextAlign.center,
                style:
                    TextStyle(color: Colors.white54, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00897B),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _requestPermission,
                  child: const Text('Grant Permission & Start',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
