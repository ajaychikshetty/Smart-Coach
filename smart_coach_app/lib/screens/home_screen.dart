import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_coach/screens/emergency_confirmation_screen.dart'
    show EmergencyConfirmationScreen;
import 'package:smart_coach/screens/train_page.dart'
    show CoachListPage, TrainApiService, TrainData, AlertData;
import 'package:smart_coach/theme/LocalStation.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

class Homescreen extends ConsumerStatefulWidget {
  const Homescreen({super.key});

  @override
  ConsumerState<Homescreen> createState() => _HomescreenState();
}

class _HomescreenState extends ConsumerState<Homescreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _fadeController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _fadeAnimation;

  static const List<LocalStation> _localStations = [
    LocalStation(name: 'CST', lat: 18.9400, lng: 72.8347, scheduledTime: '07:00'),
    LocalStation(name: 'Masjid', lat: 18.9470, lng: 72.8363, scheduledTime: '07:03'),
    LocalStation(name: 'Sandhurst Road', lat: 18.9543, lng: 72.8390, scheduledTime: '07:05'),
    LocalStation(name: 'Byculla', lat: 18.9716, lng: 72.8362, scheduledTime: '07:08'),
    LocalStation(name: 'Chinchpokli', lat: 18.9784, lng: 72.8367, scheduledTime: '07:10'),
    LocalStation(name: 'Currey Road', lat: 18.9852, lng: 72.8375, scheduledTime: '07:12'),
    LocalStation(name: 'Parel', lat: 18.9921, lng: 72.8381, scheduledTime: '07:14'),
    LocalStation(name: 'Dadar', lat: 19.0178, lng: 72.8428, scheduledTime: '07:17'),
    LocalStation(name: 'Matunga', lat: 19.0271, lng: 72.8470, scheduledTime: '07:20'),
    LocalStation(name: 'Sion', lat: 19.0393, lng: 72.8618, scheduledTime: '07:23'),
    LocalStation(name: 'Kurla', lat: 19.0654, lng: 72.8792, scheduledTime: '07:27'),
    LocalStation(name: 'Vidyavihar', lat: 19.0762, lng: 72.8912, scheduledTime: '07:30'),
    LocalStation(name: 'Ghatkopar', lat: 19.0863, lng: 72.9096, scheduledTime: '07:33'),
    LocalStation(name: 'Vikhroli', lat: 19.1058, lng: 72.9258, scheduledTime: '07:37'),
    LocalStation(name: 'Kanjurmarg', lat: 19.1162, lng: 72.9421, scheduledTime: '07:40'),
    LocalStation(name: 'Bhandup', lat: 19.1452, lng: 72.9470, scheduledTime: '07:43'),
    LocalStation(name: 'Nahur', lat: 19.1616, lng: 72.9495, scheduledTime: '07:46'),
    LocalStation(name: 'Mulund', lat: 19.1726, lng: 72.9591, scheduledTime: '07:49'),
    LocalStation(name: 'Thane', lat: 19.1852, lng: 72.9781, scheduledTime: '07:55'),
    LocalStation(name: 'Kalwa', lat: 19.1965, lng: 73.0021, scheduledTime: '07:59'),
    LocalStation(name: 'Mumbra', lat: 19.1898, lng: 73.0246, scheduledTime: '08:03'),
    LocalStation(name: 'Diva', lat: 19.2055, lng: 73.0527, scheduledTime: '08:08'),
    LocalStation(name: 'Kopar', lat: 19.2178, lng: 73.0820, scheduledTime: '08:12'),
    LocalStation(name: 'Dombivli', lat: 19.2178, lng: 73.0878, scheduledTime: '08:15'),
    LocalStation(name: 'Thakurli', lat: 19.2241, lng: 73.0987, scheduledTime: '08:18'),
    LocalStation(name: 'Kalyan', lat: 19.2403, lng: 73.1305, scheduledTime: '08:23'),
    LocalStation(name: 'Vithalwadi', lat: 19.2544, lng: 73.1490, scheduledTime: '08:27'),
    LocalStation(name: 'Ulhasnagar', lat: 19.2183, lng: 73.1634, scheduledTime: '08:31'),
    LocalStation(name: 'Ambernath', lat: 19.2024, lng: 73.1864, scheduledTime: '08:36'),
    LocalStation(name: 'Badlapur', lat: 19.1603, lng: 73.2355, scheduledTime: '08:43'),
    LocalStation(name: 'Vangani', lat: 19.1000, lng: 73.2881, scheduledTime: '08:52'),
    LocalStation(name: 'Shelu', lat: 19.0603, lng: 73.3243, scheduledTime: '08:58'),
    LocalStation(name: 'Neral', lat: 18.9950, lng: 73.3198, scheduledTime: '09:05'),
    LocalStation(name: 'Bhivpuri Road', lat: 18.9686, lng: 73.3365, scheduledTime: '09:11'),
    LocalStation(name: 'Karjat', lat: 18.9167, lng: 73.3167, scheduledTime: '09:20'),
    LocalStation(name: 'Palasdhari', lat: 18.8740, lng: 73.3234, scheduledTime: '09:27'),
    LocalStation(name: 'Kelavli', lat: 18.8430, lng: 73.3301, scheduledTime: '09:32'),
    LocalStation(name: 'Dolavli', lat: 18.8120, lng: 73.3368, scheduledTime: '09:37'),
    LocalStation(name: 'Lowjee', lat: 18.7780, lng: 73.3510, scheduledTime: '09:43'),
    LocalStation(name: 'Khopoli', lat: 18.7872, lng: 73.3430, scheduledTime: '09:48'),
  ];

  // ── Live train data ────────────────────────────────────────────────────────
  TrainData? _trainData;
  bool _trainLoading = true;
  bool _trainError = false;

  // ── Active alerts from train data ─────────────────────────────────────────
  List<AlertData> get _activeAlerts => _trainData?.alerts ?? [];

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    )..repeat(reverse: true);

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    _fetchTrain();
  }

  Future<void> _fetchTrain() async {
    setState(() {
      _trainLoading = true;
      _trainError = false;
    });
    try {
      final data = await TrainApiService.fetchTrain('12951');
      if (mounted)
        setState(() {
          _trainData = data;
          _trainLoading = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          _trainError = true;
          _trainLoading = false;
        });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  double get _screenHeight => MediaQuery.of(context).size.height;
  double rh(double value) => value * _screenHeight / 812;

  // ─── Color Palette ─────────────────────────────────────────────────────────
  static const _orange = Color(0xFFFF6B2B);
  static const _red    = Color(0xFFE53935);
  static const _green  = Color(0xFF00C853);
  static const _blue   = Color(0xFF2979FF);

  Color _bg(bool dark)          => dark ? const Color(0xFF0A0A0F) : const Color(0xFFF5F5F8);
  Color _surface(bool dark)     => dark ? const Color(0xFF14141C) : Colors.white;
  Color _border(bool dark)      => dark ? Colors.white10 : const Color(0xFFE0E0E8);
  Color _textPrimary(bool dark) => dark ? Colors.white : const Color(0xFF0D0D14);
  Color _textSub(bool dark)     => dark ? Colors.white54 : const Color(0xFF7A7A8C);

  Color _occupancyColor(int pct) {
    if (pct >= 90) return _red;
    if (pct >= 70) return _orange;
    return _green;
  }

  int _nearestStationIndex(double lat, double lng) {
    int nearestIdx = 0;
    double minDist = double.infinity;
    for (int i = 0; i < _localStations.length; i++) {
      final d = _haversineKm(lat, lng, _localStations[i].lat, _localStations[i].lng);
      if (d < minDist) {
        minDist = d;
        nearestIdx = i;
      }
    }
    return nearestIdx;
  }

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const double R = 6371;
    final double dLat = _deg2rad(lat2 - lat1);
    final double dLon = _deg2rad(lon2 - lon1);
    final double a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_deg2rad(lat1)) *
            math.cos(_deg2rad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return R * c;
  }

  double _deg2rad(double deg) => deg * (math.pi / 180);

  // ─── AppBar ────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(bool isDark) {
    final alertCount = _activeAlerts.length;

    return AppBar(
      backgroundColor: _bg(isDark),
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Row(
        children: [
          Container(
            width: 32,
            height: rh(32),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_orange, Color(0xFFFF8C42)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.train, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Text(
            "SmartCoach",
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              letterSpacing: 0.2,
              color: _textPrimary(isDark),
            ),
          ),
        ],
      ),
      actions: [
        GestureDetector(
          onTap: () => _showAlertsSheet(isDark),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 36,
                height: rh(36),
                decoration: BoxDecoration(
                  color: _surface(isDark),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _border(isDark)),
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: 18,
                  color: alertCount > 0 ? _orange : _textSub(isDark),
                ),
              ),
              if (alertCount > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: _red,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _bg(isDark), width: 1.5),
                    ),
                    child: Text(
                      alertCount > 9 ? '9+' : '$alertCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
      ],
    );
  }

  void _showAlertsSheet(bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AlertsBottomSheet(
        alerts: _activeAlerts,
        isDark: isDark,
      ),
    );
  }

  // ─── Hero Banner ───────────────────────────────────────────────────────────
  Widget _buildHeroBanner(bool isDark) {
    final speedText = (_trainData != null && !_trainLoading)
        ? "${_trainData!.gps.speedKmph.toStringAsFixed(0)} km/h"
        : "-- km/h";

    return Container(
      width: double.infinity,
      height: rh(190),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _blue.withOpacity(0.25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -30,
            right: -20,
            child: Container(
              width: 130,
              height: rh(130),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _orange.withOpacity(0.12),
              ),
            ),
          ),
          Positioned(
            bottom: -20,
            left: 80,
            child: Container(
              width: 90,
              height: rh(90),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _blue.withOpacity(0.15),
              ),
            ),
          ),
          Positioned(
            right: 20,
            top: 20,
            child: Icon(
              Icons.train_outlined,
              size: 80,
              color: Colors.white.withOpacity(0.06),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _liveChip(),
                    const SizedBox(width: 8),
                    _bannerChip(Icons.location_on_outlined, "Coach A2"),
                    const SizedBox(width: 8),
                    _bannerChip(Icons.speed_outlined, speedText),
                  ],
                ),
                SizedBox(height: rh(16)),
                const Text(
                  "Welcome aboard! 👋",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
                SizedBox(height: rh(6)),
                Text(
                  "Your smart journey companion",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.65),
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    const Icon(Icons.circle, size: 8, color: _green),
                    const SizedBox(width: 6),
                    Text(
                      "Mumbai → CSMT  ·  On Time",
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withOpacity(0.8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _orange.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _orange.withOpacity(0.4)),
                      ),
                      child: const Text(
                        "ETA 14:35",
                        style: TextStyle(
                          color: _orange,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _liveChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _green.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _green.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.3, end: 1.0),
            duration: const Duration(milliseconds: 900),
            builder: (_, v, __) => Container(
              width: 6,
              height: rh(6),
              decoration: BoxDecoration(
                color: _green.withOpacity(v),
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 5),
          const Text(
            "LIVE",
            style: TextStyle(
              color: _green,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white70),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Section Title ─────────────────────────────────────────────────────────
  Widget _buildSectionTitle(String line1, String line2, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$line1 $line2",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: _textPrimary(isDark),
            letterSpacing: 1.8,
          ),
        ),
        SizedBox(height: rh(4)),
        Container(
          width: 36,
          height: rh(3),
          decoration: BoxDecoration(
            color: _orange,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  // ─── SOS Panel ─────────────────────────────────────────────────────────────
  Widget _buildSOSPanel(bool isDark) {
    return Container(
      height: rh(200),
      decoration: BoxDecoration(
        color: _surface(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border(isDark)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (_, __) => Transform.scale(
                scale: _pulseAnimation.value,
                child: GestureDetector(
                  onTap: () => _showSOSDialog(),
                  child: Container(
                    margin: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const RadialGradient(
                        colors: [Color(0xFFFF5252), Color(0xFFB71C1C)],
                        center: Alignment.center,
                        radius: 0.85,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: _red.withOpacity(0.5),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 60,
                          height: rh(60),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.sos, size: 32, color: Colors.white),
                        ),
                        SizedBox(height: rh(10)),
                        const Text(
                          "SEND SOS",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: 1,
            height: rh(120),
            color: _border(isDark),
            margin: const EdgeInsets.symmetric(vertical: 24),
          ),
          Expanded(
            flex: 6,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.shield_outlined, color: _blue, size: 16),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Emergency Help",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _textPrimary(isDark),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: rh(10)),
                  Text(
                    "Instantly alerts TTE, RPF, and your emergency contacts with your exact coach & seat location.",
                    style: TextStyle(
                      fontSize: 12,
                      color: _textSub(isDark),
                      height: rh(1.5),
                    ),
                  ),
                  SizedBox(height: rh(12)),
                  _miniAction(Icons.phone_outlined, "Call TTE", _orange, isDark),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniAction(IconData icon, String label, Color color, bool isDark) {
    return GestureDetector(
      onTap: () {},
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 2),
          Icon(Icons.arrow_forward_ios_rounded, size: 10, color: color),
        ],
      ),
    );
  }

  void _showSOSDialog() {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        pageBuilder: (_, __, ___) => EmergencyConfirmationScreen(
          triggerSource: "SOS BUTTON",
          onConfirmed: () {
            debugPrint("🚨 SOS sent from home screen");
          },
          onCancelled: () {
            debugPrint("🚫 SOS cancelled from home screen");
          },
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

  // ─── Quick Actions ─────────────────────────────────────────────────────────
  Widget _buildQuickActions(bool isDark) {
    final actions = [
      _ActionItem(Icons.dashboard_outlined, "Train Dashboard", "Live coach data", _green, '/train'),
      _ActionItem(Icons.map_outlined, "Live Map", "Track journey", _blue, '/map'),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
      childAspectRatio: 1.55,
      children: actions.map((a) => _quickActionCard(a, isDark)).toList(),
    );
  }

  Widget _quickActionCard(_ActionItem a, bool isDark) {
    return GestureDetector(
      onTap: () {
        try {
          context.push(a.route);
        } catch (_) {}
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _surface(isDark),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border(isDark)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: a.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(a.icon, color: a.color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    a.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary(isDark),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: rh(2)),
                  Text(
                    a.subtitle,
                    style: TextStyle(fontSize: 11, color: _textSub(isDark)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Real-time Info Header ─────────────────────────────────────────────────
  Widget _buildRealTimeHeader(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          "COACH OCCUPANCY",
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: _textSub(isDark),
            letterSpacing: 1.8,
          ),
        ),
        GestureDetector(
          onTap: () {
            if (_trainData != null) {
              Navigator.push(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => CoachListPage(train: _trainData!),
                  transitionsBuilder: (_, anim, __, child) =>
                      FadeTransition(opacity: anim, child: child),
                  transitionDuration: const Duration(milliseconds: 300),
                ),
              );
            }
          },
          child: Text(
            "View All →",
            style: TextStyle(
              fontSize: 13,
              color: _trainData != null ? _orange : _textSub(isDark),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // ─── Occupancy Grid ────────────────────────────────────────────────────────
  Widget _buildOccupancyGrid(bool isDark) {
    if (_trainLoading) {
      return Container(
        height: rh(120),
        decoration: BoxDecoration(
          color: _surface(isDark),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border(isDark)),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: _orange, strokeWidth: 2.5),
              SizedBox(height: rh(10)),
              Text(
                "Fetching coach data…",
                style: TextStyle(color: _textSub(isDark), fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    if (_trainError || _trainData == null) {
      return Container(
        height: rh(80),
        decoration: BoxDecoration(
          color: _surface(isDark),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _red.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off_rounded, color: _red, size: 18),
            const SizedBox(width: 8),
            Text("Failed to load", style: TextStyle(color: _textSub(isDark), fontSize: 13)),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: _fetchTrain,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _orange.withOpacity(0.3)),
                ),
                child: Text(
                  "Retry",
                  style: TextStyle(
                    color: _orange,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final coaches = _trainData!.coaches.map((c) {
      final color = _occupancyColor(c.occupancyPercent);
      return _CoachInfo(c.coachId, c.occupancyPercent, color);
    }).toList();

    if (coaches.isEmpty) {
      return Container(
        height: rh(80),
        decoration: BoxDecoration(
          color: _surface(isDark),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border(isDark)),
        ),
        child: Center(
          child: Text(
            "No coach data available",
            style: TextStyle(color: _textSub(isDark), fontSize: 13),
          ),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.0,
      children: coaches.map((c) => _coachCard(c, isDark)).toList(),
    );
  }

  Widget _coachCard(_CoachInfo c, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surface(isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                c.name,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary(isDark),
                ),
              ),
              Container(
                width: 8,
                height: rh(8),
                decoration: BoxDecoration(color: c.color, shape: BoxShape.circle),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: c.percent / 100,
                  minHeight: rh(5),
                  backgroundColor: c.color.withOpacity(0.15),
                  valueColor: AlwaysStoppedAnimation<Color>(c.color),
                ),
              ),
              SizedBox(height: rh(5)),
              Text(
                "${c.percent}% Full",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Journey Timeline ──────────────────────────────────────────────────────
  Widget _buildJourneyTimeline(bool isDark) {
    int nearestIdx = -1;
    double nearestDist = 0;
    String nearestDistLabel = '';

    if (_trainData != null && !_trainLoading) {
      final lat = _trainData!.gps.latitude;
      final lng = _trainData!.gps.longitude;
      nearestIdx = _nearestStationIndex(lat, lng);
      nearestDist = _haversineKm(
        lat, lng,
        _localStations[nearestIdx].lat,
        _localStations[nearestIdx].lng,
      );
      nearestDistLabel = nearestDist < 1.0
          ? '${(nearestDist * 1000).toStringAsFixed(0)} m away'
          : '${nearestDist.toStringAsFixed(1)} km away';
    }

    final int windowStart = nearestIdx < 0
        ? 0
        : (nearestIdx - 2).clamp(0, _localStations.length - 1);
    final int windowEnd = nearestIdx < 0
        ? _localStations.length.clamp(0, 5)
        : (nearestIdx + 3).clamp(0, _localStations.length - 1);
    final visibleStations = nearestIdx < 0
        ? _localStations.sublist(0, math.min(5, _localStations.length))
        : _localStations.sublist(windowStart, windowEnd + 1);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.route_outlined, color: _orange, size: 18),
              const SizedBox(width: 8),
              Text(
                "Journey Timeline",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary(isDark),
                ),
              ),
              const Spacer(),
              if (_trainData != null && !_trainLoading)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _green.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _green.withOpacity(0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.speed_outlined, size: 12, color: _green),
                      const SizedBox(width: 4),
                      Text(
                        "${_trainData!.gps.speedKmph.toStringAsFixed(0)} km/h",
                        style: TextStyle(
                          color: _green,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              else if (_trainLoading)
                SizedBox(
                  width: 14,
                  height: rh(14),
                  child: CircularProgressIndicator(color: _orange, strokeWidth: 1.5),
                ),
            ],
          ),

          if (nearestIdx >= 0) ...[
            SizedBox(height: rh(14)),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _orange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _orange.withOpacity(0.25)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _orange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.location_on_rounded, size: 14, color: _orange),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Nearest Station",
                        style: TextStyle(
                          fontSize: 10,
                          color: _textSub(isDark),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _localStations[nearestIdx].name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _textPrimary(isDark),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        nearestDistLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _orange,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.my_location_outlined, size: 11, color: _textSub(isDark)),
                          const SizedBox(width: 3),
                          Text(
                            "${_trainData!.gps.latitude.toStringAsFixed(3)}°, "
                            "${_trainData!.gps.longitude.toStringAsFixed(3)}°",
                            style: TextStyle(fontSize: 10, color: _textSub(isDark)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          SizedBox(height: rh(20)),

          ...visibleStations.asMap().entries.map((entry) {
            final stationListIndex = windowStart + entry.key;
            final station = entry.value;
            final isCurrent = stationListIndex == nearestIdx;
            final isPassed = stationListIndex < nearestIdx;
            return _localTimelineItem(station, isPassed, isCurrent, isDark);
          }),

          if (nearestIdx >= 0 && windowEnd < _localStations.length - 1) ...[
            Padding(
              padding: EdgeInsets.only(left: 13, top: rh(4)),
              child: Row(
                children: [
                  Container(width: 2, height: rh(16), color: _border(isDark)),
                  const SizedBox(width: 22),
                  Text(
                    "${_localStations.length - windowEnd - 1} more station${_localStations.length - windowEnd - 1 > 1 ? 's' : ''}…",
                    style: TextStyle(
                      fontSize: 12,
                      color: _textSub(isDark),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _localTimelineItem(LocalStation station, bool passed, bool current, bool isDark) {
    final Color dotColor = current ? _orange : passed ? _green : _border(isDark);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: current ? 14 : 10,
                  height: current ? 14 : 10,
                  decoration: BoxDecoration(
                    color: current ? _orange : passed ? _green : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(color: dotColor, width: 2),
                    boxShadow: current
                        ? [BoxShadow(color: _orange.withOpacity(0.45), blurRadius: 8)]
                        : null,
                  ),
                ),
                Container(
                  width: 2,
                  height: rh(28),
                  color: passed ? _green.withOpacity(0.4) : _border(isDark),
                ),
              ],
            ),
          ),
          SizedBox(width: rh(12)),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: rh(20)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    station.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: current ? FontWeight.w800 : FontWeight.w500,
                      color: current ? _orange : passed ? _textPrimary(isDark) : _textSub(isDark),
                    ),
                  ),
                  Row(
                    children: [
                      if (current)
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _orange.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            "NEAREST",
                            style: TextStyle(
                              color: _orange,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      Text(
                        station.scheduledTime,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: current ? _orange : _textSub(isDark),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: _bg(isDark),
      appBar: _buildAppBar(isDark),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroBanner(isDark),
              SizedBox(height: rh(28)),
              _buildSectionTitle("EMERGENCY", "ACTIONS", isDark),
              SizedBox(height: rh(16)),
              _buildSOSPanel(isDark),
              SizedBox(height: rh(28)),
              _buildSectionTitle("QUICK", "ACTIONS", isDark),
              SizedBox(height: rh(16)),
              _buildQuickActions(isDark),
              SizedBox(height: rh(28)),
              _buildRealTimeHeader(isDark),
              SizedBox(height: rh(16)),
              _buildOccupancyGrid(isDark),
              SizedBox(height: rh(28)),
              _buildJourneyTimeline(isDark),
              SizedBox(height: rh(16)),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Alerts Bottom Sheet ───────────────────────────────────────────────────────
class _AlertsBottomSheet extends StatelessWidget {
  final List<AlertData> alerts;
  final bool isDark;

  const _AlertsBottomSheet({
    required this.alerts,
    required this.isDark,
  });

  static const _orange = Color(0xFFFF6B2B);
  static const _red    = Color(0xFFE53935);
  static const _green  = Color(0xFF00C853);

  Color get _bg      => isDark ? const Color(0xFF0A0A0F) : const Color(0xFFF5F5F8);
  Color get _surface => isDark ? const Color(0xFF14141C) : Colors.white;
  Color get _border  => isDark ? Colors.white10 : const Color(0xFFE0E0E8);
  Color get _textP   => isDark ? Colors.white : const Color(0xFF0D0D14);
  Color get _textS   => isDark ? Colors.white54 : const Color(0xFF7A7A8C);

  Color _priorityColor(String priority) {
    switch (priority.toUpperCase()) {
      case 'HIGH':   return _red;
      case 'MEDIUM': return _orange;
      default:       return _green;
    }
  }

  IconData _alertIcon(String type) {
    switch (type.toUpperCase()) {
      case 'OVERCROWDING': return Icons.people_alt_outlined;
      case 'DELAY':        return Icons.schedule_outlined;
      case 'MAINTENANCE':  return Icons.build_outlined;
      case 'BREAKDOWN':    return Icons.warning_amber_rounded;
      default:             return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: _border),
        ),
        child: Column(
          children: [
            // Handle
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: _border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Row(
                children: [
                  Icon(Icons.notifications_active_outlined, color: _orange, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    "Active Alerts",
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _textP,
                    ),
                  ),
                  const Spacer(),
                  if (alerts.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _red.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _red.withOpacity(0.3)),
                      ),
                      child: Text(
                        "${alerts.length} active",
                        style: TextStyle(
                          color: _red,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            Divider(color: _border, height: 1),

            // List
            Expanded(
              child: alerts.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_outline_rounded, color: _green, size: 44),
                          const SizedBox(height: 12),
                          Text(
                            "All clear — no active alerts",
                            style: TextStyle(color: _textS, fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      controller: controller,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: alerts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _alertCard(alerts[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _alertCard(AlertData alert) {
    final color = _priorityColor(alert.priority);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_alertIcon(alert.type), color: color, size: 18),
          ),
          const SizedBox(width: 12),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Type badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        alert.type,
                        style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Coach badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _border.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        "Coach ${alert.coachId}",
                        style: TextStyle(
                          color: _textS,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Priority dot + label
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      alert.priority,
                      style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (alert.message.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    alert.message,
                    style: TextStyle(fontSize: 13, color: _textP, height: 1.4),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Data Models ──────────────────────────────────────────────────────────────
class _ActionItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final String route;
  const _ActionItem(this.icon, this.title, this.subtitle, this.color, this.route);
}

class _CoachInfo {
  final String name;
  final int percent;
  final Color color;
  const _CoachInfo(this.name, this.percent, this.color);
}