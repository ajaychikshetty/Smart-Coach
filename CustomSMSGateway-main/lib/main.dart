// lib/main.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telephony/telephony.dart';

final Telephony telephony = Telephony.instance;
const String FORWARD_PREFIX = "DISASTERLINKx9040";

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final TextEditingController _ipController = TextEditingController();
  Timer? _pollingTimer;
  String? _serverIp;
  final List<String> _logs = [];
  bool _permissionsGranted = false;
  Set<String> _sentSmsIds = {}; // track forwarded SMS

  @override
  void initState() {
    super.initState();
    _initTelephony();
  }

  Future<void> saveSentSmsIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('sent_sms_ids', ids.toList());
  }

  Future<Set<String>> loadSentSmsIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('sent_sms_ids') ?? [];
    return list.toSet();
  }

  Future<void> addSentSmsId(String id) async {
    final ids = await loadSentSmsIds();
    ids.add(id);
    await saveSentSmsIds(ids);
  }

  Future<void> _initTelephony() async {
    try {
      _sentSmsIds = await loadSentSmsIds();

      bool? ok = await telephony.requestSmsPermissions;
      setState(() => _permissionsGranted = ok ?? false);
      _log("Permissions granted: ${_permissionsGranted ? 'yes' : 'no'}");
      if (_permissionsGranted) {
        _startPolling(); // Start both incoming and outgoing polling
      } else {
        _log("SMS permissions are required.");
      }
    } catch (e) {
      _log("Permission request failed: $e");
    }
  }

  void _startPolling() {
    _stopPolling();
    if (_serverIp == null || _serverIp!.isEmpty) {
      _log("Server IP empty — set it and press Connect.");
      return;
    }
    _log("Starting polling $_serverIp : every 15s");
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _pollIncomingSms();
      _pollOutgoingMessages();
    });
  }

  void _stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _log("Polling stopped");
  }

  // Poll inbox for messages starting with FORWARD_PREFIX
  Future<void> _pollIncomingSms() async {
    try {
      List<SmsMessage> messages = await telephony.getInboxSms(
        columns: [SmsColumn.ID, SmsColumn.ADDRESS, SmsColumn.BODY],
        sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.ASC)],
      );

      final now = DateTime.now();
      final oneHourAgo = now.subtract(Duration(hours: 1));

      List<SmsMessage> allMessages = await telephony.getInboxSms(
        columns: [
          SmsColumn.ID,
          SmsColumn.ADDRESS,
          SmsColumn.BODY,
          SmsColumn.DATE,
        ],
        sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
      );

      List<SmsMessage> recentMessages = allMessages.where((msg) {
        final msgTime = DateTime.fromMillisecondsSinceEpoch(msg.date ?? 0);
        return msgTime.isAfter(oneHourAgo);
      }).toList();

      for (var msg in messages) {
        final id = msg.id.toString();
        final text = msg.body ?? "";
        final sender = msg.address ?? "unknown";

        if (_sentSmsIds.contains(id)) continue; // already sent
        if (text.startsWith(FORWARD_PREFIX)) {
          if (_serverIp != null && _serverIp!.isNotEmpty) {
            final uri = Uri.parse("http://$_serverIp:8000/api/receive_sms");
            try {
              final resp = await http
                  .post(
                    uri,
                    headers: {"Content-Type": "application/json"},
                    body: jsonEncode({"from": sender, "msg": text}),
                  )
                  .timeout(const Duration(seconds: 6));
              _log(
                "Forwarded incoming SMS -> ${resp.statusCode}: ${resp.body}",
              );
              _sentSmsIds.add(id);
              saveSentSmsIds(_sentSmsIds); // mark as sent
            } catch (e) {
              _log("Failed to forward incoming SMS: $e");
            }
          } else {
            _log("Server IP not set; cannot forward incoming SMS.");
          }
        }
      }
    } catch (e) {
      _log("Error reading inbox: $e");
    }
  }

  // Poll FastAPI server for outgoing messages
  Future<void> _pollOutgoingMessages() async {
    if (_serverIp == null || _serverIp!.isEmpty) return;
    final uri = Uri.parse(
      "http://$_serverIp:8000/get_sms",
    );
    try {
      final resp = await http.get(uri).timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) {
        _log("Polling error: HTTP ${resp.statusCode}");
        return;
      }
      final data = jsonDecode(resp.body);
      if (data is Map &&
          (data['status'] == null || data['status'] != 'empty')) {
        final number = data['number']?.toString();
        final msg = data['msg']?.toString();
        if (number != null && msg != null) {
          _log("Dequeued SMS -> $number : $msg");
          await _sendSms(number, msg);
        } else {
          _log("Polling: unexpected payload: ${resp.body}");
        }
      } else {
        _logVerbose("Polling: queue empty");
      }
    } catch (e) {
      _log("Polling failed: $e");
    }
  }

  Future<void> _sendSms(String to, String message) async {
    try {
      await telephony.sendSms(to: to, message: message);
      _log("Sent SMS to $to");
    } catch (e) {
      _log("Failed to send SMS to $to: $e");
    }
  }

  void _log(String s) {
    final time = DateTime.now()
        .toIso8601String()
        .split('T')
        .last
        .substring(0, 8);
    setState(() {
      _logs.insert(0, "[$time] $s");
      if (_logs.length > 200) _logs.removeLast();
    });
  }

  void _logVerbose(String s) {
    // reduce spam — use _log if you want to keep verbose entries
    //_log(s);
  }

  @override
  void dispose() {
    _stopPolling();
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "SMS Gateway (Polling)",
      home: Scaffold(
        appBar: AppBar(title: const Text("SMS Gateway (Polling)")),
        body: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                controller: _ipController,
                decoration: const InputDecoration(
                  labelText:
                      "FastAPI Server IP (no http://, e.g. 192.168.0.102)",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ElevatedButton(
                    onPressed: () {
                      final ip = _ipController.text.trim();
                      setState(() => _serverIp = ip);
                      if (ip.isNotEmpty) _startPolling();
                    },
                    child: const Text("Connect & Start Polling"),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      _stopPolling();
                      setState(() => _serverIp = null);
                    },
                    child: const Text("Stop"),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _serverIp == null
                    ? "Not connected"
                    : "Connected to $_serverIp:8000",
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Logs:",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: ListView.builder(
                    reverse: true,
                    itemCount: _logs.length,
                    itemBuilder: (context, i) => Text(_logs[i]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
