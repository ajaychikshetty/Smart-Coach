import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:smart_coach/screens/train_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Make sure TrainApiService, TrainData, GpsData, CoachData, AppColors
// are imported from your train_page.dart
// e.g.  import 'train_page.dart';
// ─────────────────────────────────────────────────────────────────────────────

// ─── Local Station Model ──────────────────────────────────────────────────────
class _LocalStation {
  final String name;
  final double lat;
  final double lng;
  final String scheduledTime;

  const _LocalStation({
    required this.name,
    required this.lat,
    required this.lng,
    required this.scheduledTime,
  });
}

// ─── Haversine ────────────────────────────────────────────────────────────────
double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  double dLat = _deg2rad(lat2 - lat1);
  double dLon = _deg2rad(lon2 - lon1);
  double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_deg2rad(lat1)) *
          math.cos(_deg2rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _deg2rad(double deg) => deg * math.pi / 180;

// ─── CST → Kasara Central Line Stations ──────────────────────────────────────
const List<_LocalStation> _centralLineStations = [
  _LocalStation(name: 'CST',            lat: 18.9400, lng: 72.8347, scheduledTime: '07:00'),
  _LocalStation(name: 'Masjid',          lat: 18.9470, lng: 72.8363, scheduledTime: '07:03'),
  _LocalStation(name: 'Sandhurst Road',  lat: 18.9543, lng: 72.8390, scheduledTime: '07:05'),
  _LocalStation(name: 'Byculla',         lat: 18.9716, lng: 72.8362, scheduledTime: '07:08'),
  _LocalStation(name: 'Chinchpokli',     lat: 18.9784, lng: 72.8367, scheduledTime: '07:10'),
  _LocalStation(name: 'Currey Road',     lat: 18.9852, lng: 72.8375, scheduledTime: '07:12'),
  _LocalStation(name: 'Parel',           lat: 18.9921, lng: 72.8381, scheduledTime: '07:14'),
  _LocalStation(name: 'Dadar',           lat: 19.0178, lng: 72.8428, scheduledTime: '07:17'),
  _LocalStation(name: 'Matunga',         lat: 19.0271, lng: 72.8470, scheduledTime: '07:20'),
  _LocalStation(name: 'Sion',            lat: 19.0393, lng: 72.8618, scheduledTime: '07:23'),
  _LocalStation(name: 'Kurla',           lat: 19.0654, lng: 72.8792, scheduledTime: '07:27'),
  _LocalStation(name: 'Vidyavihar',      lat: 19.0762, lng: 72.8912, scheduledTime: '07:30'),
  _LocalStation(name: 'Ghatkopar',       lat: 19.0863, lng: 72.9096, scheduledTime: '07:33'),
  _LocalStation(name: 'Vikhroli',        lat: 19.1058, lng: 72.9258, scheduledTime: '07:37'),
  _LocalStation(name: 'Kanjurmarg',      lat: 19.1162, lng: 72.9421, scheduledTime: '07:40'),
  _LocalStation(name: 'Bhandup',         lat: 19.1452, lng: 72.9470, scheduledTime: '07:43'),
  _LocalStation(name: 'Nahur',           lat: 19.1616, lng: 72.9495, scheduledTime: '07:46'),
  _LocalStation(name: 'Mulund',          lat: 19.1726, lng: 72.9591, scheduledTime: '07:49'),
  _LocalStation(name: 'Thane',           lat: 19.1852, lng: 72.9781, scheduledTime: '07:55'),
  _LocalStation(name: 'Kalwa',           lat: 19.1965, lng: 73.0021, scheduledTime: '07:59'),
  _LocalStation(name: 'Mumbra',          lat: 19.1898, lng: 73.0246, scheduledTime: '08:03'),
  _LocalStation(name: 'Diva',            lat: 19.2055, lng: 73.0527, scheduledTime: '08:08'),
  _LocalStation(name: 'Kopar',           lat: 19.2178, lng: 73.0820, scheduledTime: '08:12'),
  _LocalStation(name: 'Dombivli',        lat: 19.2178, lng: 73.0878, scheduledTime: '08:15'),
  _LocalStation(name: 'Thakurli',        lat: 19.2241, lng: 73.0987, scheduledTime: '08:18'),
  _LocalStation(name: 'Kalyan',          lat: 19.2403, lng: 73.1305, scheduledTime: '08:23'),
  _LocalStation(name: 'Vithalwadi',      lat: 19.2544, lng: 73.1490, scheduledTime: '08:27'),
  _LocalStation(name: 'Ulhasnagar',      lat: 19.2183, lng: 73.1634, scheduledTime: '08:31'),
  _LocalStation(name: 'Ambernath',       lat: 19.2024, lng: 73.1864, scheduledTime: '08:36'),
  _LocalStation(name: 'Badlapur',        lat: 19.1603, lng: 73.2355, scheduledTime: '08:43'),
  _LocalStation(name: 'Vangani',         lat: 19.1000, lng: 73.2881, scheduledTime: '08:52'),
  _LocalStation(name: 'Shelu',           lat: 19.0603, lng: 73.3243, scheduledTime: '08:58'),
  _LocalStation(name: 'Neral',           lat: 18.9950, lng: 73.3198, scheduledTime: '09:05'),
  _LocalStation(name: 'Bhivpuri Road',   lat: 18.9686, lng: 73.3365, scheduledTime: '09:11'),
  _LocalStation(name: 'Karjat',          lat: 18.9167, lng: 73.3167, scheduledTime: '09:20'),
];

// ─── LiveMapPage ──────────────────────────────────────────────────────────────
class LiveMapPage extends StatefulWidget {
  const LiveMapPage({super.key});

  @override
  State<LiveMapPage> createState() => _LiveMapPageState();
}

class _LiveMapPageState extends State<LiveMapPage>
    with TickerProviderStateMixin {
  // ── animation controllers ─────────────────────────────────────────────────
  late AnimationController _fadeCtrl;
  late Animation<double> _fade;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  // ── data ──────────────────────────────────────────────────────────────────
  TrainData? _trainData;
  bool _loading = true;
  bool _error = false;

  // ── timeline expand ───────────────────────────────────────────────────────
  bool _timelineExpanded = false;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(duration: const Duration(milliseconds: 700), vsync: this)..forward();
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);

    _pulseCtrl = AnimationController(duration: const Duration(milliseconds: 1600), vsync: this)
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.85, end: 1.15)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _fetch();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = false; });
    try {
      final d = await TrainApiService.fetchTrain('12951');
      if (mounted) setState(() { _trainData = d; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = true; _loading = false; });
    }
  }

  // ── helpers ───────────────────────────────────────────────────────────────
  double get _sh => MediaQuery.of(context).size.height;
  double rh(double v) => v * _sh / 812;

  static const _orange = Color(0xFFFF6B2B);
  static const _red    = Color(0xFFE53935);
  static const _green  = Color(0xFF00C853);
  static const _blue   = Color(0xFF2979FF);

  Color _bg(bool d)          => d ? const Color(0xFF0A0A0F) : const Color(0xFFF5F5F8);
  Color _surface(bool d)     => d ? const Color(0xFF14141C) : Colors.white;
  Color _border(bool d)      => d ? Colors.white10 : const Color(0xFFE0E0E8);
  Color _textPrimary(bool d) => d ? Colors.white : const Color(0xFF0D0D14);
  Color _textSub(bool d)     => d ? Colors.white54 : const Color(0xFF7A7A8C);

  int _nearestIdx(double lat, double lng) {
    int idx = 0; double min = double.infinity;
    for (int i = 0; i < _centralLineStations.length; i++) {
      final d = _haversineKm(lat, lng, _centralLineStations[i].lat, _centralLineStations[i].lng);
      if (d < min) { min = d; idx = i; }
    }
    return idx;
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: _bg(isDark),
      body: FadeTransition(
        opacity: _fade,
        child: _loading
            ? _buildLoadingState(isDark)
            : _error || _trainData == null
                ? _buildErrorState(isDark)
                : _buildContent(isDark),
      ),
    );
  }

  // ─── Loading ──────────────────────────────────────────────────────────────
  Widget _buildLoadingState(bool isDark) {
    return Scaffold(
      backgroundColor: _bg(isDark),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A1A2E), Color(0xFF0F3460)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: _blue.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
              ),
              child: const Icon(Icons.train, color: Colors.white, size: 34),
            ),
            const SizedBox(height: 24),
            CircularProgressIndicator(color: _orange, strokeWidth: 2.5),
            const SizedBox(height: 16),
            Text("Fetching live train data…",
                style: TextStyle(color: _textSub(isDark), fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  // ─── Error ────────────────────────────────────────────────────────────────
  Widget _buildErrorState(bool isDark) {
    return Scaffold(
      backgroundColor: _bg(isDark),
      appBar: _appBar(isDark),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off_rounded, size: 56, color: _textSub(isDark)),
            const SizedBox(height: 16),
            Text("Failed to load train data", style: TextStyle(color: _textPrimary(isDark), fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text("Check your connection", style: TextStyle(color: _textSub(isDark), fontSize: 13)),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _fetch,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                decoration: BoxDecoration(
                  color: _orange.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _orange.withOpacity(0.4)),
                ),
                child: Text("Retry", style: TextStyle(color: _orange, fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Main content ─────────────────────────────────────────────────────────
  Widget _buildContent(bool isDark) {
    final train = _trainData!;
    final lat   = train.gps.latitude;
    final lng   = train.gps.longitude;
    final nearIdx = _nearestIdx(lat, lng);
    final nearStation = _centralLineStations[nearIdx];
    final dist = _haversineKm(lat, lng, nearStation.lat, nearStation.lng);
    final distLabel = dist < 1.0
        ? '${(dist * 1000).toStringAsFixed(0)} m'
        : '${dist.toStringAsFixed(1)} km';
    final alertCount = train.alerts.length;

    return Scaffold(
      backgroundColor: _bg(isDark),
      body: CustomScrollView(
        slivers: [
          // ── Sliver AppBar with map-style hero ──────────────────────────
          SliverAppBar(
            expandedHeight: rh(300),
            pinned: true,
            backgroundColor: _bg(isDark),
            elevation: 0,
            scrolledUnderElevation: 0,
            foregroundColor: _textPrimary(isDark),
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _surface(isDark).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _border(isDark)),
                ),
                child: Icon(Icons.arrow_back_ios_rounded, size: 16, color: _textPrimary(isDark)),
              ),
            ),
            actions: [
              GestureDetector(
                onTap: _fetch,
                child: Container(
                  margin: const EdgeInsets.all(10),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _surface(isDark).withOpacity(0.9),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _border(isDark)),
                  ),
                  child: Icon(Icons.refresh_rounded, size: 16, color: _orange),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _buildMapHero(isDark, train, nearStation, nearIdx, distLabel),
            ),
          ),

          // ── Train identity card ────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: _buildTrainIdentityCard(isDark, train, alertCount),
            ),
          ),

          // ── Live stats row ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: _buildLiveStatsRow(isDark, train),
            ),
          ),

          // ── Nearest station card ───────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: _buildNearestStationCard(isDark, nearStation, distLabel, lat, lng),
            ),
          ),

          // ── Journey timeline ───────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: _buildJourneyTimeline(isDark, nearIdx),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Map Hero (custom painted track map) ─────────────────────────────────
  Widget _buildMapHero(bool isDark, TrainData train, _LocalStation nearest, int nearIdx, String distLabel) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0D0D1A), Color(0xFF0F2040), Color(0xFF0A1628)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          // Grid background
          CustomPaint(painter: _GridPainter(Colors.white.withOpacity(0.04)), size: Size.infinite),

          // Track line painter
          CustomPaint(
            painter: _TrackPainter(
              stations: _centralLineStations,
              nearestIdx: nearIdx,
              trainLat: train.gps.latitude,
              trainLng: train.gps.longitude,
            ),
            size: Size.infinite,
          ),

          // Top gradient fade
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              height: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, _bg(isDark)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // Live badge top-right
          Positioned(
            top: 60, right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _green.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _green.withOpacity(0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, __) => Container(
                      width: 7, height: 7,
                      decoration: BoxDecoration(
                        color: _green.withOpacity(_pulse.value.clamp(0.0, 1.0)),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text("LIVE TRACKING",
                      style: TextStyle(color: _green, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                ],
              ),
            ),
          ),

          // Train position badge center-bottom
          Positioned(
            bottom: 90, left: 0, right: 0,
            child: Center(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) => Transform.scale(
                  scale: 0.95 + (_pulse.value - 0.85).clamp(0.0, 0.3) * 0.3,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: _orange,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: _orange.withOpacity(0.5), blurRadius: 16, offset: const Offset(0, 4))],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.train, color: Colors.white, size: 14),
                            const SizedBox(width: 6),
                            Text(
                              "TRAIN_${train.trainId}  ·  ${train.gps.speedKmph.toStringAsFixed(0)} km/h",
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 2, height: 10, color: _orange.withOpacity(0.6)),
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(color: _orange, shape: BoxShape.circle),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Train Identity Card ───────────────────────────────────────────────────
  Widget _buildTrainIdentityCard(bool isDark, TrainData train, int alertCount) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border(isDark)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.06), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          // Train icon
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1A1A2E), Color(0xFF0F3460)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: _blue.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: const Icon(Icons.train, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "TRAIN ${train.trainId}",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: _textPrimary(isDark),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Mumbai Central Line  ·  CST → Kasara",
                  style: TextStyle(fontSize: 12, color: _textSub(isDark)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _infoChip(Icons.access_time_outlined, _fmtTime(train.timestamp), _blue, isDark),
                    const SizedBox(width: 8),
                    if (alertCount > 0)
                      _infoChip(Icons.warning_rounded, "$alertCount Alert${alertCount > 1 ? 's' : ''}", _red, isDark)
                    else
                      _infoChip(Icons.check_circle_outline, "All Clear", _green, isDark),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Live Stats Row ────────────────────────────────────────────────────────
  Widget _buildLiveStatsRow(bool isDark, TrainData train) {
    final totalPax = train.coaches.fold(0.0, (s, c) => s + c.crowdEstimate).round();
    final avgOcc = train.coaches.isEmpty
        ? 0
        : (train.coaches.fold(0, (s, c) => s + c.occupancyPercent) / train.coaches.length).round();

    return Row(
      children: [
        Expanded(child: _statCard(Icons.speed_outlined, "${train.gps.speedKmph.toStringAsFixed(0)}", "km/h", _green, isDark)),
        const SizedBox(width: 12),
        Expanded(child: _statCard(Icons.people_outline, "$totalPax", "Riders", _blue, isDark)),
        const SizedBox(width: 12),
        Expanded(child: _statCard(Icons.bar_chart_rounded, "$avgOcc%", "Avg Occ.", _orange, isDark)),
        const SizedBox(width: 12),
        Expanded(child: _statCard(Icons.train_outlined, "${train.coaches.length}", "Coaches", const Color(0xFF9C27B0), isDark)),
      ],
    );
  }

  Widget _statCard(IconData icon, String val, String label, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: _surface(isDark),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border(isDark)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 8),
          Text(val, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _textPrimary(isDark))),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 10, color: _textSub(isDark))),
        ],
      ),
    );
  }

  // ─── Nearest Station Card ─────────────────────────────────────────────────
  Widget _buildNearestStationCard(bool isDark, _LocalStation station, String distLabel, double lat, double lng) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_orange.withOpacity(0.12), _orange.withOpacity(0.04)],
          begin: Alignment.centerLeft, end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _orange.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, __) {
              final t = (_pulse.value - 0.85).clamp(0.0, 0.3);
              return Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: _orange.withOpacity(0.1 + t * 0.33),
                  shape: BoxShape.circle,
                  border: Border.all(color: _orange.withOpacity(0.4), width: 2),
                ),
                child: const Icon(Icons.location_on_rounded, color: _orange, size: 22),
              );
            },
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Nearest Station",
                  style: TextStyle(fontSize: 11, color: _textSub(isDark), fontWeight: FontWeight.w600, letterSpacing: 0.5),
                ),
                const SizedBox(height: 4),
                Text(
                  station.name,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _textPrimary(isDark)),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.my_location_outlined, size: 11, color: _textSub(isDark)),
                    const SizedBox(width: 4),
                    Text(
                      "${lat.toStringAsFixed(4)}°N, ${lng.toStringAsFixed(4)}°E",
                      style: TextStyle(fontSize: 11, color: _textSub(isDark)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _orange,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: _orange.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 3))],
                ),
                child: Text(
                  distLabel,
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "away",
                style: TextStyle(fontSize: 11, color: _textSub(isDark)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Journey Timeline ──────────────────────────────────────────────────────
  Widget _buildJourneyTimeline(bool isDark, int nearIdx) {
    // Windowed: 3 before → all after (or collapse to 2 before + 4 after)
    final windowStart = (_timelineExpanded ? 0 : (nearIdx - 2)).clamp(0, _centralLineStations.length - 1);
    final windowEnd   = (_timelineExpanded ? _centralLineStations.length - 1 : (nearIdx + 4)).clamp(0, _centralLineStations.length - 1);
    final visible     = _centralLineStations.sublist(windowStart, windowEnd + 1);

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
          // Header
          Row(
            children: [
              Icon(Icons.route_outlined, color: _orange, size: 18),
              const SizedBox(width: 8),
              Text(
                "Journey Timeline",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _textPrimary(isDark)),
              ),
              const Spacer(),
              // Expand/collapse
              GestureDetector(
                onTap: () => setState(() => _timelineExpanded = !_timelineExpanded),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _orange.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _timelineExpanded ? "Collapse" : "All Stations",
                        style: TextStyle(color: _orange, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _timelineExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                        size: 14, color: _orange,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: rh(8)),

          // Progress bar
          _buildProgressBar(isDark, nearIdx),

          SizedBox(height: rh(20)),

          // Stations
          ...visible.asMap().entries.map((e) {
            final globalIdx = windowStart + e.key;
            final station   = e.value;
            final isCurrent = globalIdx == nearIdx;
            final isPassed  = globalIdx < nearIdx;
            return _timelineItem(station, isPassed, isCurrent, isDark);
          }),

          // More stations hint
          if (!_timelineExpanded && windowEnd < _centralLineStations.length - 1)
            Padding(
              padding: EdgeInsets.only(left: 13, top: rh(4)),
              child: Row(
                children: [
                  Container(width: 2, height: rh(16), color: _border(isDark)),
                  const SizedBox(width: 22),
                  GestureDetector(
                    onTap: () => setState(() => _timelineExpanded = true),
                    child: Text(
                      "${_centralLineStations.length - windowEnd - 1} more stations  →",
                      style: TextStyle(fontSize: 12, color: _orange, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(bool isDark, int nearIdx) {
    final progress = nearIdx / (_centralLineStations.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_centralLineStations.first.name, style: TextStyle(fontSize: 11, color: _textSub(isDark))),
            Text(_centralLineStations.last.name, style: TextStyle(fontSize: 11, color: _textSub(isDark))),
          ],
        ),
        const SizedBox(height: 6),
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: _border(isDark),
                valueColor: AlwaysStoppedAnimation<Color>(_orange),
              ),
            ),
            // Train dot on progress bar
            Positioned(
              left: (MediaQuery.of(context).size.width - 80) * progress - 5,
              top: -2,
              child: Container(
                width: 10, height: 10,
                decoration: BoxDecoration(
                  color: _orange,
                  shape: BoxShape.circle,
                  border: Border.all(color: _surface(isDark), width: 2),
                  boxShadow: [BoxShadow(color: _orange.withOpacity(0.5), blurRadius: 6)],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          "${(progress * 100).toStringAsFixed(0)}% of journey complete  ·  "
          "${_centralLineStations.length - nearIdx - 1} stations remaining",
          style: TextStyle(fontSize: 11, color: _textSub(isDark)),
        ),
      ],
    );
  }

  Widget _timelineItem(_LocalStation station, bool passed, bool current, bool isDark) {
    final Color dotColor = current ? _orange : passed ? _green : _border(isDark);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                // Only animate the current (HERE) dot — plain Container for all others
                if (current)
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, __) {
                      final t = (_pulse.value - 0.85).clamp(0.0, 0.3);
                      return Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: _orange,
                          shape: BoxShape.circle,
                          border: Border.all(color: _orange, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: _orange.withOpacity(0.3 + t * 1.3),
                              blurRadius: 8 + t * 26,
                            ),
                          ],
                        ),
                      );
                    },
                  )
                else
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: passed ? _green : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(color: dotColor, width: 2),
                    ),
                  ),
                // Connector line — plain color, no gradient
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
                            "HERE",
                            style: TextStyle(color: _orange, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1),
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

  // ─── Helper widgets ────────────────────────────────────────────────────────
  Widget _infoChip(IconData icon, String label, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  AppBar _appBar(bool isDark) => AppBar(
    backgroundColor: _bg(isDark),
    elevation: 0,
    scrolledUnderElevation: 0,
    foregroundColor: _textPrimary(isDark),
    title: Text("Live Map", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: _textPrimary(isDark))),
  );

  String _fmtTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

// ─── Track Painter ─────────────────────────────────────────────────────────────
// Renders a schematic track line with station dots
class _TrackPainter extends CustomPainter {
  final List<_LocalStation> stations;
  final int nearestIdx;
  final double trainLat;
  final double trainLng;

  _TrackPainter({
    required this.stations,
    required this.nearestIdx,
    required this.trainLat,
    required this.trainLng,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (stations.isEmpty) return;

    // Project lat/lng into canvas coordinates
    final minLat = stations.map((s) => s.lat).reduce(math.min);
    final maxLat = stations.map((s) => s.lat).reduce(math.max);
    final minLng = stations.map((s) => s.lng).reduce(math.min);
    final maxLng = stations.map((s) => s.lng).reduce(math.max);

    Offset project(double lat, double lng) {
      final px = ((lng - minLng) / (maxLng - minLng + 0.0001)) * (size.width * 0.75) + size.width * 0.12;
      final py = size.height - ((lat - minLat) / (maxLat - minLat + 0.0001)) * (size.height * 0.70) - size.height * 0.15;
      return Offset(px, py);
    }

    final points = stations.map((s) => project(s.lat, s.lng)).toList();

    // Track (passed) — green
    final passedPaint = Paint()
      ..color = const Color(0xFF00C853).withOpacity(0.7)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Track (upcoming) — white dim
    final upcomingPaint = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], i < nearestIdx ? passedPaint : upcomingPaint);
    }

    // Station dots
    for (int i = 0; i < points.length; i++) {
      final isCurrent = i == nearestIdx;
      final isPassed  = i < nearestIdx;
      final dotColor = isCurrent
          ? const Color(0xFFFF6B2B)
          : isPassed
              ? const Color(0xFF00C853)
              : Colors.white.withOpacity(0.25);
      final dotRadius = isCurrent ? 7.0 : 4.0;

      if (isCurrent) {
        // Glow ring
        canvas.drawCircle(
          points[i],
          12,
          Paint()..color = const Color(0xFFFF6B2B).withOpacity(0.2),
        );
      }

      canvas.drawCircle(points[i], dotRadius, Paint()..color = dotColor);

      // Station label for current + neighbours
      if ((i - nearestIdx).abs() <= 2) {
        final style = isCurrent
            ? const TextStyle(color: Color(0xFFFF6B2B), fontSize: 9, fontWeight: FontWeight.w800)
            : TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 8);
        final tp = TextPainter(
          text: TextSpan(text: stations[i].name, style: style),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 70);
        tp.paint(canvas, points[i].translate(-tp.width / 2, isCurrent ? -22 : -18));
      }
    }

    // Train position dot (actual GPS projected)
    final trainPos = project(trainLat, trainLng);
    canvas.drawCircle(trainPos, 5, Paint()..color = const Color(0xFFFF6B2B));
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.nearestIdx != nearestIdx || old.trainLat != trainLat;
}

// ─── Grid Painter ─────────────────────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  final Color color;
  _GridPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..strokeWidth = 0.8;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}