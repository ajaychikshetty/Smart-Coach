import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// ─── Data Models ──────────────────────────────────────────────────────────────
class TrainData {
  final String trainId;
  final DateTime timestamp;
  final GpsData gps;
  final List<CoachData> coaches;
  final List<AlertData> alerts;

  TrainData({
    required this.trainId,
    required this.timestamp,
    required this.gps,
    required this.coaches,
    required this.alerts,
  });

  factory TrainData.fromJson(Map<String, dynamic> json) {
    return TrainData(
      trainId: json['train_id'] ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      gps: GpsData.fromJson(json['gps'] ?? {}),
      coaches: (json['coaches'] as List<dynamic>? ?? [])
          .map((c) => CoachData.fromJson(c))
          .toList(),
      alerts: (json['alerts'] as List<dynamic>? ?? [])
          .map((a) => AlertData.fromJson(a))
          .toList(),
    );
  }
}

class GpsData {
  final double latitude;
  final double longitude;
  final double speedKmph;

  GpsData({
    required this.latitude,
    required this.longitude,
    required this.speedKmph,
  });

  factory GpsData.fromJson(Map<String, dynamic> json) => GpsData(
    latitude: (json['latitude'] ?? 0.0).toDouble(),
    longitude: (json['longitude'] ?? 0.0).toDouble(),
    speedKmph: (json['speed_kmph'] ?? 0.0).toDouble(),
  );
}

class CoachData {
  final String coachId;
  final DateTime lastUpdated;
  final double crowdEstimate;
  final String status;

  CoachData({
    required this.coachId,
    required this.lastUpdated,
    required this.crowdEstimate,
    required this.status,
  });

  factory CoachData.fromJson(Map<String, dynamic> json) => CoachData(
    coachId: json['coach_id'] ?? '',
    lastUpdated:
        DateTime.tryParse(json['last_updated'] ?? '') ?? DateTime.now(),
    crowdEstimate: (json['crowd_estimate'] ?? 0.0).toDouble(),
    status: json['status'] ?? 'UNKNOWN',
  );

  bool get isOvercrowded => status.toUpperCase() == 'OVERCROWDED';
  bool get hasAlert => isOvercrowded;

  int get occupancyPercent => crowdEstimate > 100 ? 100 : crowdEstimate.round();
}

class AlertData {
  final String coachId;
  final String type;
  final String message;
  final String priority;

  AlertData({
    required this.coachId,
    required this.type,
    required this.message,
    required this.priority,
  });

  factory AlertData.fromJson(Map<String, dynamic> json) => AlertData(
    coachId: json['coach_id'] ?? '',
    type: json['type'] ?? '',
    message: json['message'] ?? '',
    priority: json['priority'] ?? 'LOW',
  );
}

// ─── API Service ──────────────────────────────────────────────────────────────
class TrainApiService {
  static const String _baseUrl =
      'https://wv1tw7pa6b.execute-api.ap-south-1.amazonaws.com/train';

  static Future<TrainData> fetchTrain(String trainId) async {
    final uri = Uri.parse('$_baseUrl/$trainId');
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      return TrainData.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw Exception('Server returned ${response.statusCode}');
  }
}

// ─── Shared Design Tokens ─────────────────────────────────────────────────────
class AppColors {
  static const orange = Color(0xFFFF6B2B);
  static const red = Color(0xFFE53935);
  static const green = Color(0xFF00C853);
  static const blue = Color(0xFF2979FF);
  static const purple = Color(0xFF9C27B0);

  static Color bg(bool dark) =>
      dark ? const Color(0xFF0A0A0F) : const Color(0xFFF5F5F8);
  static Color surface(bool dark) =>
      dark ? const Color(0xFF14141C) : Colors.white;
  static Color border(bool dark) =>
      dark ? Colors.white10 : const Color(0xFFE0E0E8);
  static Color textPrimary(bool dark) =>
      dark ? Colors.white : const Color(0xFF0D0D14);
  static Color textSub(bool dark) =>
      dark ? Colors.white54 : const Color(0xFF7A7A8C);

  static Color occupancy(int pct) {
    if (pct >= 90) return red;
    if (pct >= 70) return orange;
    return green;
  }
}

// ─── TrainPage ────────────────────────────────────────────────────────────────
class TrainPage extends StatefulWidget {
  const TrainPage({super.key});

  @override
  State<TrainPage> createState() => _TrainPageState();
}

class _TrainPageState extends State<TrainPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fade;

  static const List<String> _trainIds = ['12951'];
  late List<Future<TrainData>> _futures;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    )..forward();
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _futures = _trainIds.map((id) => TrainApiService.fetchTrain(id)).toList();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {
    _futures = _trainIds.map((id) => TrainApiService.fetchTrain(id)).toList();
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: _buildAppBar('Train Monitoring', isDark, showBack: false),
      body: FadeTransition(
        opacity: _fade,
        child: RefreshIndicator(
          color: AppColors.orange,
          backgroundColor: AppColors.surface(isDark),
          onRefresh: () async => _refresh(),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            itemCount: _trainIds.length,
            itemBuilder: (_, i) => FutureBuilder<TrainData>(
              future: _futures[i],
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _loadingCard(isDark);
                }
                if (snapshot.hasError) {
                  return _errorCard(_trainIds[i], isDark, onRetry: _refresh);
                }
                final train = snapshot.data!;
                return _TrainCard(
                  train: train,
                  isDark: isDark,
                  onTap: () => Navigator.push(
                    context,
                    _route(CoachListPage(train: train)),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadingCard(bool isDark) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    height: 160,
    decoration: BoxDecoration(
      color: AppColors.surface(isDark),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border(isDark)),
    ),
    child: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppColors.orange, strokeWidth: 2.5),
          const SizedBox(height: 12),
          Text(
            "Fetching live train data…",
            style: TextStyle(color: AppColors.textSub(isDark), fontSize: 13),
          ),
        ],
      ),
    ),
  );

  Widget _errorCard(
    String trainId,
    bool isDark, {
    required VoidCallback onRetry,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.surface(isDark),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.red.withOpacity(0.4)),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.wifi_off_rounded,
            color: AppColors.red,
            size: 24,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "TRAIN_$trainId",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Failed to load. Pull down to retry.",
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSub(isDark),
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: onRetry,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.orange.withOpacity(0.3)),
            ),
            child: const Icon(
              Icons.refresh_rounded,
              color: AppColors.orange,
              size: 18,
            ),
          ),
        ),
      ],
    ),
  );
}

// ─── Train Card ───────────────────────────────────────────────────────────────
class _TrainCard extends StatelessWidget {
  final TrainData train;
  final bool isDark;
  final VoidCallback onTap;

  const _TrainCard({
    required this.train,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final alerts = train.alerts.length;
    final hasAlert = alerts > 0;
    final totalPax = train.coaches
        .fold(0.0, (s, c) => s + c.crowdEstimate)
        .round();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasAlert
                ? AppColors.red.withOpacity(0.6)
                : AppColors.border(isDark),
            width: hasAlert ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: hasAlert
                  ? AppColors.red.withOpacity(0.08)
                  : Colors.black.withOpacity(isDark ? 0.3 : 0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: hasAlert
                            ? [AppColors.red, const Color(0xFFB71C1C)]
                            : [AppColors.blue, const Color(0xFF1565C0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.train,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "TRAIN_${train.trainId}",
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary(isDark),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.speed_outlined,
                              size: 12,
                              color: AppColors.textSub(isDark),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              "${train.gps.speedKmph.toStringAsFixed(0)} km/h",
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSub(isDark),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(
                              Icons.location_on_outlined,
                              size: 12,
                              color: AppColors.textSub(isDark),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              "${train.gps.latitude.toStringAsFixed(3)}°N",
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSub(isDark),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (hasAlert)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.red.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.red.withOpacity(0.4),
                        ),
                      ),
                      child: Text(
                        "$alerts Alert${alerts > 1 ? 's' : ''}",
                        style: const TextStyle(
                          color: AppColors.red,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSub(isDark),
                  ),
                ],
              ),
            ),

            Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.bg(isDark),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _stat("${train.coaches.length}", "Coaches", AppColors.orange),
                  _statDiv(isDark),
                  _stat("$totalPax", "Passengers", AppColors.blue),
                  _statDiv(isDark),
                  _stat(
                    "$alerts",
                    "Alerts",
                    alerts > 0 ? AppColors.red : AppColors.green,
                  ),
                ],
              ),
            ),

            if (train.coaches.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Row(
                  children: train.coaches.map((c) {
                    final color = c.isOvercrowded
                        ? AppColors.red
                        : AppColors.occupancy(c.occupancyPercent);
                    return Expanded(
                      child: Tooltip(
                        message: "${c.coachId}: ${c.status}",
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          height: 6,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String val, String label, Color color) => Column(
    children: [
      Text(
        val,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
    ],
  );

  Widget _statDiv(bool isDark) =>
      Container(width: 1, height: 28, color: AppColors.border(isDark));
}

// ─── CoachListPage ────────────────────────────────────────────────────────────
// 3 hardcoded coach slots: C1, C2, C3.
// The Pi sends data for one coach at a time via the API.
// Whichever coachId matches a slot gets its grid updated; others show "Waiting for data...".

class CoachListPage extends StatefulWidget {
  final TrainData train;
  const CoachListPage({super.key, required this.train});

  @override
  State<CoachListPage> createState() => _CoachListPageState();
}

class _CoachListPageState extends State<CoachListPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fade;

  // The 3 fixed coach slots — always shown regardless of API data.
  static const List<String> _hardcodedCoachIds = ['C1', 'C2', 'C3'];

  // Map from coachId → CoachData, populated as the Pi sends data.
  // Starts empty; each slot shows "Waiting for data..." until its coach arrives.
  final Map<String, CoachData> _coachDataMap = {};
  final Map<String, List<AlertData>> _coachAlertsMap = {};

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _ingestApiData(widget.train);
  }

  @override
  void didUpdateWidget(CoachListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.train != widget.train) {
      setState(() {
        _coachDataMap.clear();
        _coachAlertsMap.clear();
      });
      _ingestApiData(widget.train);
    }
  }

  // Pull whatever coaches came from the API and slot them into the map.
  // Only coaches whose IDs match one of [_hardcodedCoachIds] are stored.
  void _ingestApiData(TrainData train) {
    // Add setState here so the UI rebuilds after populating the map
    setState(() {
      for (final coach in train.coaches) {
        debugPrint(
          '🔍 Checking coach: ${coach.coachId} against $_hardcodedCoachIds',
        );
        if (_hardcodedCoachIds.contains(coach.coachId)) {
          _coachDataMap[coach.coachId] = coach;
          debugPrint(
            '✅ Slotted: ${coach.coachId} | ${coach.status} | ${coach.crowdEstimate}',
          );
        } else {
          debugPrint('⚠️ Skipped (ID mismatch): "${coach.coachId}"');
        }
      }
      for (final alert in train.alerts) {
        if (_hardcodedCoachIds.contains(alert.coachId)) {
          _coachAlertsMap.putIfAbsent(alert.coachId, () => []).add(alert);
        }
      }
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  int get _activeAlertCount =>
      _coachAlertsMap.values.fold(0, (s, l) => s + l.length);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final alertCount = _activeAlertCount;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: _buildAppBar("TRAIN_${widget.train.trainId}", isDark),
      body: FadeTransition(
        opacity: _fade,
        child: Column(
          children: [
            if (alertCount > 0) _alertBanner(alertCount, isDark),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                itemCount: _hardcodedCoachIds.length,
                itemBuilder: (_, i) {
                  final id = _hardcodedCoachIds[i];
                  final coachData =
                      _coachDataMap[id]; // null = not yet received
                  final alerts = _coachAlertsMap[id] ?? [];
                  return _CoachGrid(
                    coachId: id,
                    coach: coachData,
                    alerts: alerts,
                    isDark: isDark,
                    onTap: coachData == null
                        ? null
                        : () => Navigator.push(
                            context,
                            _route(
                              CoachDetailsPage(
                                coach: coachData,
                                train: widget.train,
                                alerts: alerts,
                              ),
                            ),
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _alertBanner(int count, bool isDark) => Container(
    margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.red.withOpacity(0.15),
          AppColors.red.withOpacity(0.05),
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.red.withOpacity(0.4)),
    ),
    child: Row(
      children: [
        const Icon(Icons.warning_rounded, color: AppColors.red, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            "$count coach${count > 1 ? 'es require' : ' requires'} immediate attention",
            style: const TextStyle(
              color: AppColors.red,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}

// ─── Coach Grid Card ──────────────────────────────────────────────────────────
// Shows a full-detail grid when data is available, or a "Waiting for data..."
// placeholder when the Pi hasn't sent this coach's data yet.

class _CoachGrid extends StatelessWidget {
  final String coachId;
  final CoachData? coach; // null = not yet received from Pi
  final List<AlertData> alerts;
  final bool isDark;
  final VoidCallback? onTap;

  const _CoachGrid({
    required this.coachId,
    required this.coach,
    required this.alerts,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: coach == null
                ? AppColors.border(isDark)
                : (coach!.hasAlert
                      ? AppColors.red.withOpacity(0.6)
                      : AppColors.border(isDark)),
            width: (coach?.hasAlert ?? false) ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: (coach?.hasAlert ?? false)
                  ? AppColors.red.withOpacity(0.08)
                  : Colors.black.withOpacity(isDark ? 0.2 : 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: coach == null ? _waitingBody() : _dataBody(),
      ),
    );
  }

  // ── Waiting placeholder ──
  Widget _waitingBody() => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row
        Row(
          children: [
            _coachIcon(
              AppColors.blue.withOpacity(0.15),
              AppColors.blue.withOpacity(0.3),
              AppColors.blue,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Coach $coachId",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary(isDark),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    "No data received yet",
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSub(isDark),
                    ),
                  ),
                ],
              ),
            ),
            _waitingBadge(),
          ],
        ),
        const SizedBox(height: 18),

        // 2×2 stat grid — all dashes
        _statGrid(isDark, null),
        const SizedBox(height: 16),

        // Waiting label
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.bg(isDark),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border(isDark)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.textSub(isDark),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                "Waiting for data...",
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSub(isDark),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // ── Live data body ──
  Widget _dataBody() {
    final c = coach!;
    final oColor = c.isOvercrowded
        ? AppColors.red
        : AppColors.occupancy(c.occupancyPercent);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              _coachIcon(
                c.hasAlert
                    ? AppColors.red.withOpacity(0.15)
                    : AppColors.blue.withOpacity(0.12),
                c.hasAlert
                    ? AppColors.red.withOpacity(0.4)
                    : AppColors.blue.withOpacity(0.3),
                c.hasAlert ? AppColors.red : AppColors.blue,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Coach $coachId",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "${c.crowdEstimate.toStringAsFixed(0)} riders · ${c.status}",
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSub(isDark),
                      ),
                    ),
                  ],
                ),
              ),
              _statusBadge(c),
              if (onTap != null) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSub(isDark),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),

          // 2×2 stat grid
          _statGrid(isDark, c),
          const SizedBox(height: 16),

          // Occupancy bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Occupancy",
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSub(isDark),
                    ),
                  ),
                  Text(
                    "${c.occupancyPercent}%",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: oColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (c.occupancyPercent / 100).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: oColor.withOpacity(0.15),
                  valueColor: AlwaysStoppedAnimation<Color>(oColor),
                ),
              ),
            ],
          ),

          // Alert chips
          if (alerts.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: alerts
                  .map(
                    (a) => _chip(
                      Icons.warning_amber_rounded,
                      a.type,
                      AppColors.orange,
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ── 2×2 stat grid ──
  Widget _statGrid(bool isDark, CoachData? c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bg(isDark),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _gridStat(
                  Icons.people_outline,
                  "Passengers",
                  c == null ? "—" : c.crowdEstimate.toStringAsFixed(0),
                  AppColors.blue,
                  isDark,
                ),
              ),
              Container(width: 1, height: 40, color: AppColors.border(isDark)),
              Expanded(
                child: _gridStat(
                  Icons.bar_chart_rounded,
                  "Occupancy",
                  c == null ? "—" : "${c.occupancyPercent}%",
                  AppColors.orange,
                  isDark,
                ),
              ),
            ],
          ),
          Container(
            height: 1,
            color: AppColors.border(isDark),
            margin: const EdgeInsets.symmetric(vertical: 10),
          ),
          Row(
            children: [
              Expanded(
                child: _gridStat(
                  c == null
                      ? Icons.help_outline
                      : (c.isOvercrowded
                            ? Icons.people_alt
                            : Icons.check_circle_outline),
                  "Status",
                  c == null ? "—" : c.status,
                  c == null
                      ? AppColors.textSub(isDark)
                      : (c.isOvercrowded ? AppColors.red : AppColors.green),
                  isDark,
                ),
              ),
              Container(width: 1, height: 40, color: AppColors.border(isDark)),
              Expanded(
                child: _gridStat(
                  Icons.notifications_outlined,
                  "Alerts",
                  c == null ? "—" : "${alerts.length}",
                  alerts.isEmpty ? AppColors.green : AppColors.red,
                  isDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _gridStat(
    IconData icon,
    String label,
    String value,
    Color color,
    bool isDark,
  ) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textSub(isDark),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _coachIcon(Color bg, Color borderColor, Color iconColor) => Container(
    width: 46,
    height: 46,
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: borderColor),
    ),
    child: Center(
      child: Text(
        coachId,
        style: TextStyle(
          color: iconColor,
          fontWeight: FontWeight.w900,
          fontSize: 14,
        ),
      ),
    ),
  );

  Widget _statusBadge(CoachData c) {
    final isOk = !c.hasAlert;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (isOk ? AppColors.green : AppColors.red).withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isOk ? AppColors.green : AppColors.red).withOpacity(0.4),
        ),
      ),
      child: Text(
        isOk ? "SAFE" : "ALERT",
        style: TextStyle(
          color: isOk ? AppColors.green : AppColors.red,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _waitingBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.grey.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.grey.withOpacity(0.3)),
    ),
    child: Text(
      "PENDING",
      style: TextStyle(
        color: Colors.grey.shade500,
        fontSize: 10,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.1,
      ),
    ),
  );

  Widget _chip(IconData icon, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(0.35)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}

// ─── CoachDetailsPage ─────────────────────────────────────────────────────────
class CoachDetailsPage extends StatefulWidget {
  final CoachData coach;
  final TrainData train;
  final List<AlertData> alerts;

  const CoachDetailsPage({
    super.key,
    required this.coach,
    required this.train,
    required this.alerts,
  });

  @override
  State<CoachDetailsPage> createState() => _CoachDetailsPageState();
}

class _CoachDetailsPageState extends State<CoachDetailsPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  CoachData get c => widget.coach;
  TrainData get t => widget.train;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final oColor = c.isOvercrowded
        ? AppColors.red
        : AppColors.occupancy(c.occupancyPercent);

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: _buildAppBar("Coach ${c.coachId}", isDark),
      body: FadeTransition(
        opacity: _fade,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...widget.alerts.map(
                (a) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _alertBanner(a, isDark),
                ),
              ),

              _heroCard(isDark, oColor),
              const SizedBox(height: 20),

              _sectionLabel("STATUS", isDark),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _statusCard(
                      "Crowd Status",
                      c.isOvercrowded ? "⚠️ Overcrowded" : "✓ Normal",
                      c.isOvercrowded ? AppColors.red : AppColors.green,
                      isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statusCard(
                      "Passengers",
                      "${c.crowdEstimate.toStringAsFixed(0)} riders",
                      AppColors.blue,
                      isDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              _sectionLabel("COACH INFORMATION", isDark),
              const SizedBox(height: 12),
              _infoCard(isDark),
              const SizedBox(height: 20),

              _sectionLabel("GPS LOCATION", isDark),
              const SizedBox(height: 12),
              _gpsCard(isDark),
              const SizedBox(height: 20),

              if (widget.alerts.isNotEmpty) ...[
                _sectionLabel("ACTIVE ALERTS", isDark),
                const SizedBox(height: 12),
                ...widget.alerts.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _alertDetailCard(a, isDark),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              if (c.hasAlert) _actionButtons(isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _alertBanner(AlertData alert, bool isDark) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.red.withOpacity(0.15),
          AppColors.red.withOpacity(0.05),
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.red.withOpacity(0.5)),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.red.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.warning_rounded,
            color: AppColors.red,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${alert.priority} PRIORITY · ${alert.type}",
                style: const TextStyle(
                  color: AppColors.red,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                alert.message,
                style: TextStyle(
                  color: AppColors.textPrimary(isDark),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _heroCard(bool isDark, Color oColor) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: AppColors.blue.withOpacity(0.2),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.train, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "TRAIN_${t.trainId}",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.6),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Coach ${c.coachId}",
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.speed_outlined,
                        size: 13,
                        color: Colors.white.withOpacity(0.5),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        "${t.gps.speedKmph.toStringAsFixed(0)} km/h",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _statusBadgeDetail(),
          ],
        ),
        const SizedBox(height: 20),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Occupancy",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.6),
                  ),
                ),
                Text(
                  "${c.crowdEstimate.toStringAsFixed(0)} riders · ${c.occupancyPercent}%",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: oColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (c.occupancyPercent / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Colors.white.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation<Color>(oColor),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _statusBadgeDetail() {
    final isOk = !c.hasAlert;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: (isOk ? AppColors.green : AppColors.red).withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isOk ? AppColors.green : AppColors.red).withOpacity(0.4),
        ),
      ),
      child: Text(
        isOk ? "SAFE" : "ALERT",
        style: TextStyle(
          color: isOk ? AppColors.green : AppColors.red,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _statusCard(String title, String value, Color color, bool isDark) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSub(isDark),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      );

  Widget _infoCard(bool isDark) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface(isDark),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border(isDark)),
    ),
    child: Column(
      children: [
        _detailRow(
          Icons.people_outline,
          "Crowd Estimate",
          "${c.crowdEstimate.toStringAsFixed(0)} riders",
          AppColors.blue,
          isDark,
        ),
        _divider(isDark),
        _detailRow(
          Icons.info_outline,
          "Status",
          c.status,
          c.isOvercrowded ? AppColors.red : AppColors.green,
          isDark,
        ),
        _divider(isDark),
        _detailRow(
          Icons.access_time_outlined,
          "Last Updated",
          _fmt(c.lastUpdated),
          AppColors.purple,
          isDark,
        ),
      ],
    ),
  );

  Widget _gpsCard(bool isDark) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface(isDark),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border(isDark)),
    ),
    child: Column(
      children: [
        _detailRow(
          Icons.my_location_outlined,
          "Latitude",
          "${t.gps.latitude.toStringAsFixed(4)}°N",
          AppColors.green,
          isDark,
        ),
        _divider(isDark),
        _detailRow(
          Icons.explore_outlined,
          "Longitude",
          "${t.gps.longitude.toStringAsFixed(4)}°E",
          AppColors.green,
          isDark,
        ),
        _divider(isDark),
        _detailRow(
          Icons.speed_outlined,
          "Speed",
          "${t.gps.speedKmph.toStringAsFixed(1)} km/h",
          AppColors.orange,
          isDark,
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          height: 110,
          decoration: BoxDecoration(
            color: AppColors.bg(isDark),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border(isDark)),
          ),
          child: Stack(
            children: [
              CustomPaint(
                painter: _GridPainter(AppColors.border(isDark)),
                size: Size.infinite,
              ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.green.withOpacity(0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.green.withOpacity(0.5),
                        ),
                      ),
                      child: const Icon(
                        Icons.location_on,
                        color: AppColors.green,
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "${t.gps.latitude.toStringAsFixed(4)}°N, ${t.gps.longitude.toStringAsFixed(4)}°E",
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSub(isDark),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _alertDetailCard(AlertData alert, bool isDark) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface(isDark),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.orange.withOpacity(0.3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.orange.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                alert.priority,
                style: const TextStyle(
                  color: AppColors.orange,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              alert.type,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary(isDark),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          alert.message,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSub(isDark),
            height: 1.4,
          ),
        ),
      ],
    ),
  );

  Widget _actionButtons(bool isDark) => Row(
    children: [
      Expanded(
        child: _actionBtn(
          Icons.phone_outlined,
          "Call TTE",
          AppColors.blue,
          isDark,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: _actionBtn(
          Icons.local_police_outlined,
          "Alert RPF",
          AppColors.red,
          isDark,
        ),
      ),
    ],
  );

  Widget _actionBtn(IconData icon, String label, Color color, bool isDark) =>
      GestureDetector(
        onTap: () {},
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _sectionLabel(String text, bool isDark) => Row(
    children: [
      Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: AppColors.textSub(isDark),
          letterSpacing: 1.8,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(child: Container(height: 1, color: AppColors.border(isDark))),
    ],
  );

  Widget _detailRow(
    IconData icon,
    String label,
    String value,
    Color iconColor,
    bool isDark,
  ) => Row(
    children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 16, color: iconColor),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          label,
          style: TextStyle(fontSize: 13, color: AppColors.textSub(isDark)),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary(isDark),
        ),
      ),
    ],
  );

  Widget _divider(bool isDark) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Divider(height: 1, color: AppColors.border(isDark)),
  );

  String _fmt(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

// ─── Grid Painter ─────────────────────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  final Color color;
  _GridPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.8;
    const step = 20.0;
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

// ─── Shared helpers ───────────────────────────────────────────────────────────
PreferredSizeWidget _buildAppBar(
  String title,
  bool isDark, {
  bool showBack = true,
}) {
  return AppBar(
    backgroundColor: AppColors.bg(isDark),
    elevation: 0,
    scrolledUnderElevation: 0,
    foregroundColor: AppColors.textPrimary(isDark),
    title: Text(
      title,
      style: TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 18,
        color: AppColors.textPrimary(isDark),
      ),
    ),
  );
}

Widget _emptyState(String msg, bool isDark) => Center(
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.train_outlined, size: 48, color: AppColors.textSub(isDark)),
      const SizedBox(height: 12),
      Text(
        msg,
        style: TextStyle(color: AppColors.textSub(isDark), fontSize: 14),
      ),
    ],
  ),
);

PageRoute _route(Widget page) => PageRouteBuilder(
  pageBuilder: (_, __, ___) => page,
  transitionsBuilder: (_, anim, __, child) =>
      FadeTransition(opacity: anim, child: child),
  transitionDuration: const Duration(milliseconds: 300),
);
