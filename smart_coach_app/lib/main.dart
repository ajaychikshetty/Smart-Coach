import 'dart:async';
import 'dart:math';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:smart_coach/screens/emergency_confirmation_screen.dart'
    show EmergencyConfirmationScreen;
import 'package:vibration/vibration.dart';
import 'package:shake/shake.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:smart_coach/l10n/app_localizations.dart';
import 'theme/theme.dart';
import 'theme/theme_provider.dart' show themeModeProvider;
import 'utils/constants.dart';
import 'utils/page_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  // 🔥 MethodChannel (volume button trigger)
  static const platform = MethodChannel('emergency_channel');

  // 🔥 Shake
  late ShakeDetector _shakeDetector;
  bool _shakeTriggered = false;

  // 🔥 Fall detection
  StreamSubscription? _accelerometerSub;
  bool _fallTriggered = false;

  @override
  void initState() {
    super.initState();

    // 🎯 Volume button trigger (native)
    platform.setMethodCallHandler((call) async {
      if (call.method == "trigger_alert") {
        triggerEmergency("VOLUME");
      }
    });

    // 🎯 Shake trigger
    _shakeDetector = ShakeDetector.autoStart(
      shakeThresholdGravity: 3.5,
      onPhoneShake: (ShakeEvent event) {
        if (!_shakeTriggered) {
          _shakeTriggered = true;
          triggerEmergency("SHAKE");

          Future.delayed(const Duration(seconds: 5), () {
            _shakeTriggered = false;
          });
        }
      },
    );

    // 🎯 Fall detection
    _accelerometerSub = accelerometerEvents.listen((event) {
      double acc = sqrt(
        event.x * event.x + event.y * event.y + event.z * event.z,
      );

      // detect free fall
      if (acc < 2 && !_fallTriggered) {
        Future.delayed(const Duration(milliseconds: 300), () {
          // detect impact
          if (acc > 20 && !_fallTriggered) {
            _fallTriggered = true;
            triggerEmergency("FALL");

            Future.delayed(const Duration(seconds: 5), () {
              _fallTriggered = false;
            });
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _shakeDetector.stopListening();
    _accelerometerSub?.cancel();
    super.dispose();
  }

  // 🔥 Haptic pattern
  Future<void> emergencyHaptic() async {
    if (await Vibration.hasVibrator()) {
      Vibration.vibrate(pattern: [0, 300, 150, 300, 150, 500]);
    }
  }

  // Replace the triggerEmergency method:
  void triggerEmergency(String source) async {
    debugPrint("🚨 EMERGENCY triggered via $source");

    HapticFeedback.heavyImpact();

    // Get the current navigator context
    final context = router.routerDelegate.navigatorKey.currentContext;
    if (context == null) return;

    // Show the confirmation screen as a full-screen modal
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        pageBuilder: (_, __, ___) => EmergencyConfirmationScreen(
          triggerSource: source,
          onConfirmed: () => sendEmergencyToAWS(source),
          onCancelled: () => debugPrint("🚫 Emergency cancelled by user"),
        ),
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  // Add this helper method to _MyAppState:
  Future<String> _getDeviceId() async {
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    try {
      if (Theme.of(context).platform == TargetPlatform.android) {
        // On Android → uses ANDROID_ID (unique per device + app signing key)
        final AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        return androidInfo
            .id; // stable, survives reboots, resets on factory reset
      } else if (Theme.of(context).platform == TargetPlatform.iOS) {
        // On iOS → uses identifierForVendor (unique per app vendor)
        final IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        return iosInfo.identifierForVendor ?? 'unknown-ios';
      }
    } catch (e) {
      debugPrint("⚠️ Could not get device ID: $e");
    }
    return 'unknown-device';
  }


Future<void> sendEmergencyToAWS(String source) async {
  final results = await Future.wait([
    _getDeviceId(),
    _getLocation(),
  ]);

  final String deviceId = results[0] as String;
  final Map<String, dynamic> locationData = results[1] as Map<String, dynamic>;

  final payload = {
    "device_id": deviceId,
    "train_id": "12951",
    "coach_id": "C2",
    "location": {
      "latitude": locationData["latitude"]?.toString(),
      "longitude": locationData["longitude"]?.toString(),
    },
    "type": "EMERGENCY",
    "priority": "HIGH",
    "timestamp": DateTime.now().toIso8601String(),
  };

  try {
    final response = await http.post(
      Uri.parse('https://uzfvcan017.execute-api.ap-south-1.amazonaws.com/alert'), // 👈 confirm this path
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    debugPrint("✅ AWS response: ${response.statusCode} ${response.body}");
  } catch (e) {
    debugPrint("❌ Failed to send to AWS: $e");
  }
}
  
  
  // Extract location into its own method so sendEmergencyToAWS stays clean:
  Future<Map<String, dynamic>> _getLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 8),
        );
        final List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        String? address;
        String? landmark;
        if (placemarks.isNotEmpty) {
          final Placemark p = placemarks.first;
          address = [
            p.street,
            p.subLocality,
            p.locality,
            p.administrativeArea,
          ].where((s) => s != null && s.isNotEmpty).join(', ');
          landmark = p.subLocality ?? p.locality;
        }
        return {
          "latitude": position.latitude,
          "longitude": position.longitude,
          "accuracy_meters": position.accuracy.toStringAsFixed(1),
          "address": address,
          "nearest_landmark": landmark,
        };
      }
    } catch (e) {
      debugPrint("⚠️ Location fetch failed: $e");
    }
    return {
      "latitude": null,
      "longitude": null,
      "accuracy_meters": null,
      "address": null,
      "nearest_landmark": null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
