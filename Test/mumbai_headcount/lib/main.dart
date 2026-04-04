import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_image_compress/flutter_image_compress.dart';

// ─────────────────────────────────────────────
//  Entry point
// ─────────────────────────────────────────────
List<CameraDescription> _cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  _cameras = await availableCameras();
  runApp(const MumbaiHeadcountApp());
}

const String kServerUrl = 'https://smart-coach.onrender.com/predict';
const String kHealthUrl = 'https://smart-coach.onrender.com/health';

class MumbaiHeadcountApp extends StatelessWidget {
  const MumbaiHeadcountApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mumbai Local Headcount',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF3B30),
          secondary: Color(0xFFFF9500),
        ),
      ),
      home: const HeadcountScreen(),
    );
  }
}

// ─────────────────────────────────────────────
//  API Service with warmup + compress + retry
// ─────────────────────────────────────────────
class ApiService {
  /// Pings the health endpoint to wake Render from sleep.
  static Future<void> _warmUp() async {
    try {
      await http
          .get(Uri.parse(kHealthUrl))
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      // Best-effort — ignore failures
    }
  }

  /// Compresses [imageFile] to reduce upload size and server processing time.
  static Future<File> _compressImage(File file) async {
    final targetPath =
        '${file.parent.path}/compressed_${file.uri.pathSegments.last}';
    final result = await FlutterImageCompress.compressAndGetFile(
      file.path,
      targetPath,
      quality: 72,
      minWidth: 1280,
      minHeight: 720,
    );
    return result != null ? File(result.path) : file;
  }

  /// Sends [imageFile] to the FastAPI server.
  /// Warms up the server first, compresses the image, and retries up to 3×.
  /// Returns {count: int, annotatedImageBytes: Uint8List}
  static Future<({int count, Uint8List annotatedBytes})> predict(
      File imageFile) async {
    // 1. Wake the server
    await _warmUp();
    await Future.delayed(const Duration(seconds: 2));

    // 2. Compress image
    final compressed = await _compressImage(imageFile);

    // 3. Send with retries
    const maxAttempts = 3;
    Exception? lastError;

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final uri = Uri.parse(kServerUrl);
        final request = http.MultipartRequest('POST', uri)
          ..files.add(
              await http.MultipartFile.fromPath('image', compressed.path));

        final streamed = await request
            .send()
            .timeout(const Duration(seconds: 180));
        final response = await http.Response.fromStream(streamed)
            .timeout(const Duration(seconds: 180));

        if (response.statusCode == 502 || response.statusCode == 503) {
          lastError =
              Exception('Server unavailable (${response.statusCode}). '
                  'Attempt $attempt of $maxAttempts.');
          if (attempt < maxAttempts) {
            await Future.delayed(Duration(seconds: 5 * attempt));
            continue;
          }
          throw lastError;
        }

        if (response.statusCode != 200) {
          throw Exception(
              'Server error ${response.statusCode}: ${response.body}');
        }

        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final count = json['count'] as int;
        final b64 = json['annotated_image'] as String;
        final bytes = base64Decode(b64);
        return (count: count, annotatedBytes: bytes);

      } on http.ClientException catch (e) {
        lastError = Exception(
          e.message.contains('Connection closed')
              ? 'Server closed the connection (likely timed out). '
                  'Attempt $attempt of $maxAttempts.'
              : 'Connection error: ${e.message}',
        );
        if (attempt < maxAttempts) {
          await Future.delayed(Duration(seconds: 5 * attempt));
          continue;
        }
      } on TimeoutException {
        lastError =
            Exception('Request timed out. Attempt $attempt of $maxAttempts.');
        if (attempt < maxAttempts) {
          await Future.delayed(Duration(seconds: 5 * attempt));
          continue;
        }
      } on SocketException catch (e) {
        throw Exception(
            'Cannot reach server. Check your internet connection.\n$e');
      }
    }

    throw lastError ??
        Exception('All $maxAttempts attempts failed. Please try again.');
  }
}

// ─────────────────────────────────────────────
//  Main screen
// ─────────────────────────────────────────────
class HeadcountScreen extends StatefulWidget {
  const HeadcountScreen({super.key});

  @override
  State<HeadcountScreen> createState() => _HeadcountScreenState();
}

enum _ScreenState { camera, processing, result }

class _HeadcountScreenState extends State<HeadcountScreen>
    with TickerProviderStateMixin {
  CameraController? _cameraController;

  _ScreenState _screenState = _ScreenState.camera;
  Uint8List? _annotatedImageBytes;
  int _headCount = 0;
  String? _errorMessage;
  String _processingStatus = 'Waking up server…';

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  late AnimationController _resultCtrl;
  late Animation<double> _resultFade;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _resultCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _resultFade =
        CurvedAnimation(parent: _resultCtrl, curve: Curves.easeOut);

    _initCamera();
  }

  Future<void> _initCamera() async {
    if (_cameras.isEmpty) {
      setState(() => _errorMessage = 'No cameras found on device.');
      return;
    }

    final cam = _cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => _cameras.first,
    );

    _cameraController = CameraController(
      cam,
      ResolutionPreset.max,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    await _cameraController!.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _capture() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _screenState != _ScreenState.camera) return;

    setState(() {
      _screenState = _ScreenState.processing;
      _processingStatus = 'Waking up server…';
      _errorMessage = null;
    });

    try {
      final xFile = await _cameraController!.takePicture();
      final file = File(xFile.path);

      // Update status message after warmup delay
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted && _screenState == _ScreenState.processing) {
          setState(() => _processingStatus = 'Compressing image…');
        }
      });
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted && _screenState == _ScreenState.processing) {
          setState(() => _processingStatus = 'Detecting heads with YOLO…');
        }
      });

      final result = await ApiService.predict(file);

      if (mounted) {
        setState(() {
          _headCount = result.count;
          _annotatedImageBytes = result.annotatedBytes;
          _screenState = _ScreenState.result;
        });
        _resultCtrl.forward(from: 0);
      }
    } on SocketException {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Cannot reach server.\nCheck your internet connection.';
          _screenState = _ScreenState.camera;
        });
      }
    } on http.ClientException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message.contains('Connection closed')
              ? 'Server timed out.\nTap scan to try again — it may need to warm up.'
              : 'Connection error: ${e.message}';
          _screenState = _ScreenState.camera;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = '$e';
          _screenState = _ScreenState.camera;
        });
      }
    }
  }

  void _reset() {
    _resultCtrl.reverse().then((_) {
      if (mounted) {
        setState(() {
          _screenState = _ScreenState.camera;
          _annotatedImageBytes = null;
          _headCount = 0;
          _errorMessage = null;
          _processingStatus = 'Waking up server…';
        });
      }
    });
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _pulseCtrl.dispose();
    _resultCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Background layer ──
          if (_screenState == _ScreenState.camera ||
              _screenState == _ScreenState.processing)
            _CameraPreviewLayer(controller: _cameraController),

          if (_screenState == _ScreenState.result &&
              _annotatedImageBytes != null)
            _ResultLayer(
              imageBytes: _annotatedImageBytes!,
              fadeAnim: _resultFade,
            ),

          // ── Processing overlay ──
          if (_screenState == _ScreenState.processing)
            _ProcessingOverlay(statusText: _processingStatus),

          // ── Top bar ──
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopBar(
              count: _headCount,
              showCount: _screenState == _ScreenState.result,
            ),
          ),

          // ── Error banner ──
          if (_errorMessage != null)
            Positioned(
              bottom: 120,
              left: 24,
              right: 24,
              child: _ErrorBanner(
                message: _errorMessage!,
                onDismiss: () => setState(() => _errorMessage = null),
              ),
            ),

          // ── Bottom controls ──
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _BottomControls(
              screenState: _screenState,
              pulseAnim: _pulseAnim,
              onCapture: _capture,
              onReset: _reset,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Camera preview layer
// ─────────────────────────────────────────────
class _CameraPreviewLayer extends StatelessWidget {
  final CameraController? controller;
  const _CameraPreviewLayer({required this.controller});

  @override
  Widget build(BuildContext context) {
    if (controller == null || !controller!.value.isInitialized) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Color(0xFFFF3B30)),
            SizedBox(height: 16),
            Text('Initialising camera…',
                style: TextStyle(color: Colors.white54, fontSize: 14)),
          ],
        ),
      );
    }

    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: controller!.value.previewSize!.height,
            height: controller!.value.previewSize!.width,
            child: CameraPreview(controller!),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Result layer
// ─────────────────────────────────────────────
class _ResultLayer extends StatelessWidget {
  final Uint8List imageBytes;
  final Animation<double> fadeAnim;

  const _ResultLayer({
    required this.imageBytes,
    required this.fadeAnim,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: fadeAnim,
      child: Image.memory(
        imageBytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Top bar
// ─────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final int count;
  final bool showCount;
  const _TopBar({required this.count, required this.showCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 20,
        right: 20,
        bottom: 16,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black87, Colors.transparent],
        ),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF3B30),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'MUMBAI LOCAL',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.5,
                    ),
                  ),
                ],
              ),
              const Text(
                'HEADCOUNT AI',
                style: TextStyle(
                  color: Color(0xFFFF9500),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const Spacer(),
          if (showCount)
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.elasticOut,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFF3B30),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF3B30).withOpacity(0.5),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people_rounded,
                      color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white24),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.fiber_manual_record,
                      color: Color(0xFFFF3B30), size: 8),
                  SizedBox(width: 6),
                  Text('LIVE',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Processing overlay — now shows dynamic status
// ─────────────────────────────────────────────
class _ProcessingOverlay extends StatelessWidget {
  final String statusText;
  const _ProcessingOverlay({required this.statusText});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.65),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 72,
                  height: 72,
                  child: CircularProgressIndicator(
                    valueColor:
                        const AlwaysStoppedAnimation(Color(0xFFFF3B30)),
                    strokeWidth: 3,
                  ),
                ),
                const Icon(Icons.people_rounded,
                    color: Colors.white, size: 28),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'DETECTING HEADS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.5,
              ),
            ),
            const SizedBox(height: 6),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: Text(
                statusText,
                key: ValueKey(statusText),
                style:
                    const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'This may take up to 60 seconds\non first use.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white30, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Bottom controls
// ─────────────────────────────────────────────
class _BottomControls extends StatelessWidget {
  final _ScreenState screenState;
  final Animation<double> pulseAnim;
  final VoidCallback onCapture;
  final VoidCallback onReset;

  const _BottomControls({
    required this.screenState,
    required this.pulseAnim,
    required this.onCapture,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.only(
        top: 24,
        bottom: bottomPad + 32,
        left: 40,
        right: 40,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black, Colors.transparent],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (screenState == _ScreenState.camera) ...[
            const _SideHint(icon: Icons.grid_on_rounded, label: 'GRID'),
            const SizedBox(width: 32),
            ScaleTransition(
              scale: pulseAnim,
              child: _CaptureButton(onTap: onCapture),
            ),
            const SizedBox(width: 32),
            const _SideHint(icon: Icons.tune_rounded, label: 'TUNE'),
          ],
          if (screenState == _ScreenState.result) ...[
            GestureDetector(
              onTap: onReset,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF3B30), Color(0xFFFF6B35)],
                  ),
                  borderRadius: BorderRadius.circular(50),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF3B30).withOpacity(0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded,
                        color: Colors.white, size: 20),
                    SizedBox(width: 10),
                    Text(
                      'NEW SCAN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (screenState == _ScreenState.processing)
            const SizedBox(height: 88),
        ],
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  final VoidCallback onTap;
  const _CaptureButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.35),
              blurRadius: 20,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFF3B30),
            ),
            child: const Icon(Icons.people_alt_rounded,
                color: Colors.white, size: 34),
          ),
        ),
      ),
    );
  }
}

class _SideHint extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SideHint({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white38, size: 22),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(
              color: Colors.white24,
              fontSize: 9,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            )),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  Error banner
// ─────────────────────────────────────────────
class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;
  const _ErrorBanner({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C0A0A),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: const Color(0xFFFF3B30).withOpacity(0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: Color(0xFFFF3B30), size: 20),
          const SizedBox(width: 12),
          Expanded(
              child: Text(message,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 13))),
          GestureDetector(
            onTap: onDismiss,
            child: const Icon(Icons.close_rounded,
                color: Colors.white38, size: 18),
          ),
        ],
      ),
    );
  }
}