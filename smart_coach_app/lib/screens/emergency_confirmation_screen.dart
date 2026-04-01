import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

class EmergencyConfirmationScreen extends StatefulWidget {
  final String triggerSource;
  final VoidCallback onConfirmed;
  final VoidCallback onCancelled;

  const EmergencyConfirmationScreen({
    super.key,
    required this.triggerSource,
    required this.onConfirmed,
    required this.onCancelled,
  });

  @override
  State<EmergencyConfirmationScreen> createState() =>
      _EmergencyConfirmationScreenState();
}

class _EmergencyConfirmationScreenState
    extends State<EmergencyConfirmationScreen>
    with SingleTickerProviderStateMixin {
  static const int _totalSeconds = 15;
  int _secondsLeft = _totalSeconds;
  Timer? _timer;
  bool _sent = false;
  bool _cancelled = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Alert the user so they know it was triggered
    HapticFeedback.heavyImpact();
    Vibration.vibrate(pattern: [0, 300, 150, 300, 150, 500]); // 👈 add this

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        t.cancel();
        _autoSend();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _autoSend() {
    if (_cancelled || _sent) return;
    setState(() => _sent = true);
    HapticFeedback.heavyImpact();
    widget.onConfirmed();
    Navigator.of(context).pop();
  }

  void _sendNow() {
    _timer?.cancel();
    _autoSend();
  }

  void _cancel() {
    _timer?.cancel();
    setState(() => _cancelled = true);
    HapticFeedback.lightImpact();
    widget.onCancelled();
    Navigator.of(context).pop();
  }

  // ── Colors ────────────────────────────────────────────────────────────────
  static const _bgColor = Color(0xFF0A0A0F);
  static const _surfaceColor = Color(0xFF14141C);
  static const _red = Color(0xFFE53935);
  static const _redLight = Color(0x2EE53935);
  static const _textPrimary = Colors.white;
  static const _textSub = Color(0x80FFFFFF);
  static const _borderColor = Color(0x1AFFFFFF);

  @override
  Widget build(BuildContext context) {
    final progress = 1 - (_secondsLeft / _totalSeconds);

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            children: [
              const Spacer(),

              // ── Pulsing warning icon ────────────────────────────────────
              ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _redLight,
                    border: Border.all(color: _red.withOpacity(0.4), width: 2),
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: _red,
                    size: 44,
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // ── Title ──────────────────────────────────────────────────
              const Text(
                "Send emergency alert?",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 10),

              const Text(
                "TTE, RPF, and your emergency contacts will be\n"
                "notified with your exact coach & location.",
                style: TextStyle(fontSize: 14, color: _textSub, height: 1.6),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 28),

              // ── Info card ──────────────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: _surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _borderColor),
                ),
                child: Column(
                  children: [
                    _infoRow("Trigger", widget.triggerSource, _red),
                    const SizedBox(height: 8),
                    _infoRow("Train", "12951 · Coach C2", _textPrimary),
                    const SizedBox(height: 8),
                    _infoRow("Status", "Alerting TTE + RPF", _textPrimary),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Countdown progress bar ─────────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Auto-sending in",
                        style: TextStyle(fontSize: 13, color: _textSub),
                      ),
                      Text(
                        "${_secondsLeft}s",
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: _borderColor,
                      valueColor: const AlwaysStoppedAnimation<Color>(_red),
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // ── Send now button ────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _sendNow,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    "Send now",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ── Cancel button ──────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _cancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _textPrimary,
                    side: const BorderSide(color: _borderColor),
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    "Cancel",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: _textSub)),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
