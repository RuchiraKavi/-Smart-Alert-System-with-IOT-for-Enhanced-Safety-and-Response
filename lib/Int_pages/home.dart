import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:http/http.dart' as http;
import 'package:rxdart/rxdart.dart';
import 'common_layout.dart';
import 'package:untitled1/services/prediction_listener_service.dart'; // Import service

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseReference sensorRef =
      FirebaseDatabase.instance.ref().child('sensor_data');
  final DatabaseReference predictionRef =
      FirebaseDatabase.instance.ref().child('prediction');

  late final Stream<Map<String, dynamic>> combinedStream;

  String previousStatus = 'normal';
  bool _isDialogShown = false;
  Timer? _accidentTimer;
  bool accidentConfirmed = false;

  final String esp32Ip = '192.168.43.242'; // Ensure this is correct

  @override
  void initState() {
    super.initState();
    combinedStream =
        Rx.combineLatest2<DatabaseEvent, DatabaseEvent, Map<String, dynamic>>(
      sensorRef.onValue,
      predictionRef.onValue,
      (sensorEvent, predictionEvent) {
        final sensorDataRaw = sensorEvent.snapshot.value ?? {};
        final predictionDataRaw = predictionEvent.snapshot.value ?? {};

        final sensorData = sensorDataRaw is Map
            ? Map<String, dynamic>.from(sensorDataRaw as Map)
            : <String, dynamic>{};
        final predictionData = predictionDataRaw is Map
            ? Map<String, dynamic>.from(predictionDataRaw as Map)
            : <String, dynamic>{};

        return {
          'pitch': sensorData['pitch'] ?? 0.0,
          'roll': sensorData['roll'] ?? 0.0,
          'speed': sensorData['speed'] ?? 0.0,
          'status': predictionData['status'] ?? 'normal',
        };
      },
    );
    listenToStatus();
  }

  @override
  void dispose() {
    _accidentTimer?.cancel();
    super.dispose();
  }

  Future<void> sendContactsToESP() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception("User not logged in.");

      print("✅ User ID: $uid");

      final contactsSnapshot = await FirebaseFirestore.instance
          .collection('contact')
          .where('uid', isEqualTo: uid)
          .orderBy('order')
          .get();

      final numbers =
          contactsSnapshot.docs.map((doc) => doc['number'].toString()).toList();

      if (numbers.isEmpty) throw Exception("No emergency contacts found.");

      final safemateDoc = await FirebaseFirestore.instance
          .collection('safemate')
          .doc(uid)
          .get();

      if (!safemateDoc.exists) throw Exception("Vehicle info not found.");

      final vehicleNumber =
          safemateDoc.data()?['vehicle_number']?.toString() ?? '';

      if (vehicleNumber.isEmpty) {
        throw Exception("Vehicle number is empty.");
      }

      final numbersPayload = numbers.join(',');
      final url =
          'http://$esp32Ip/sendAlert?numbers=$numbersPayload&vehicle_number=$vehicleNumber';

      print("📡 Sending contacts and vehicle number to ESP32:");
      print("➡️ URL: $url");

      final response =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 20));

      print("✅ Response status: ${response.statusCode}");
      print("📨 Response body: ${response.body}");

      if (response.statusCode != 200) {
        throw Exception("ESP32 rejected the request.");
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('✅ Contacts and vehicle number sent successfully.')),
        );
      }
    } catch (e, stack) {
      print("❌ Error sending contacts to ESP32: $e");
      print("📋 Stack trace: $stack");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send alerts: ${e.toString()}')),
        );
      }
    }
  }

  void listenToStatus() {
    predictionRef.onValue.listen((event) {
      final value = event.snapshot.value;
      if (value == null || value is! Map) return;

      final currentStatus = value['status'] ?? 'normal';

      debugPrint(
          'Status update: $currentStatus, previousStatus: $previousStatus, isDialogShown: $_isDialogShown');

      if (currentStatus == 'accident' &&
          previousStatus != 'accident' &&
          !_isDialogShown) {
        debugPrint('⚠️ Accident detected, showing dialog...');
        _isDialogShown = true;
        showAccidentDialog(context);
      } else if (currentStatus == 'normal' && previousStatus == 'accident') {
        debugPrint('✅ Status back to Normal, resetting dialog flag.');
        _isDialogShown = false;
      }

      previousStatus = currentStatus;
    });
  }

  void showAccidentDialog(BuildContext context) {
    int countdown = 30;
    bool cancelled = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            _accidentTimer =
                Timer.periodic(const Duration(seconds: 1), (timer) {
              if (cancelled || !context.mounted) {
                timer.cancel();
                return;
              }

              if (countdown > 0) {
                setDialogState(() => countdown--);
              }

              if (countdown <= 0) {
                timer.cancel();
                accidentConfirmed = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted && Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                    sendContactsToESP();
                    PredictionListenerService()
                        .generateAccidentReport(); // Generate report now
                  }
                });
              }
            });

            return AlertDialog(
              title: const Text("⚠️ Accident Detected"),
              content: Text(
                "Sending alerts in $countdown seconds...",
                style: const TextStyle(fontSize: 14),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    cancelled = true;
                    accidentConfirmed = false;
                    _accidentTimer?.cancel();
                    Navigator.of(context).pop();
                    _isDialogShown = false;
                  },
                  child: const Text("Cancel"),
                ),
              ],
            );
          },
        );
      },
    ).then((_) {
      _accidentTimer?.cancel();
      _isDialogShown = false;
    });
  }

  Widget _buildSensorBox(String label, dynamic value, Color color) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: color.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
      ),
      child: Text(
        "$label: ${value is num ? value.toStringAsFixed(2) : value}",
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CommonLayout(
      selectedIndex: 0,
      body: Container(
        width: double.infinity,
        height: MediaQuery.of(context).size.height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.redAccent, Colors.black],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: StreamBuilder<Map<String, dynamic>>(
          stream: combinedStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: Text(
                  "No data available",
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
              );
            }

            final data = snapshot.data!;
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Live Sensor Data',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildSensorBox("Pitch", data['pitch'], Colors.orangeAccent),
                  _buildSensorBox("Roll", data['roll'], Colors.blueAccent),
                  _buildSensorBox("Speed", data['speed'], Colors.greenAccent),
                  _buildSensorBox(
                      "Status", data['status'].toString(), Colors.redAccent),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
