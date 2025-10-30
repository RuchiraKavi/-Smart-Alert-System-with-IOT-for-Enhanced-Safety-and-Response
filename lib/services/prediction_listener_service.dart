import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PredictionListenerService {
  // Singleton pattern
  static final PredictionListenerService _instance =
      PredictionListenerService._internal();

  factory PredictionListenerService() => _instance;
  PredictionListenerService._internal();

  final DatabaseReference predictionRef =
      FirebaseDatabase.instance.ref().child('prediction');
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  String? _lastStatus;
  bool accidentConfirmed = false;
  StreamSubscription<DatabaseEvent>? _predictionSubscription;

  /// Start listening for accident predictions
  void startListening() {
    // Avoid duplicate subscriptions
    _predictionSubscription?.cancel();

    _predictionSubscription = predictionRef.onValue.listen((event) async {
      final data = event.snapshot.value;
      if (data == null || data is! Map) return;

      final predictionData = Map<dynamic, dynamic>.from(data);
      final String? status = predictionData['status']?.toString();

      // Accident detected & wasn't the last status
      if (_lastStatus?.toLowerCase() != 'accident' &&
          status?.toLowerCase() == 'accident') {
        _lastStatus = 'Accident';
        print("⚠️ Accident detected in background!");

        // Wait 15 seconds for confirmation
        Timer(const Duration(seconds: 30), () async {
          if (!accidentConfirmed) {
            print("🚫 Accident not confirmed. Skipping report.");
            _lastStatus = 'Normal';
            return;
          }

          await generateAccidentReport();
          accidentConfirmed = false;
          _lastStatus = 'Normal';
        });
      }

      // Status back to normal
      if (status?.toLowerCase() == 'normal') {
        _lastStatus = 'Normal';
      }
    });
  }

  /// Stop listening to avoid memory leaks
  void stopListening() {
    _predictionSubscription?.cancel();
    _predictionSubscription = null;
  }

  /// Generate and save an accident report in Firestore
  Future<void> generateAccidentReport() async {
    try {
      // 1️⃣ Get current user email from Realtime Database
      final userEmailSnapshot = await FirebaseDatabase.instance
          .ref()
          .child('current_device_user')
          .child('email')
          .once();

      final String? userEmail = userEmailSnapshot.snapshot.value?.toString();
      if (userEmail == null || userEmail.isEmpty) {
        print("❌ No user email found.");
        return;
      }

      // 2️⃣ Find the user in Firestore
      final querySnapshot = await firestore
          .collection('safemate')
          .where('email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        print("❌ No user found for email: $userEmail");
        return;
      }

      final userDoc = querySnapshot.docs.first;
      final docData = userDoc.data();
      final userId = userDoc.id;

      // 3️⃣ Get user's emergency contact
      final contactSnapshot = await firestore
          .collection('contact')
          .where('uid', isEqualTo: userId)
          .limit(1)
          .get();

      final contactData = contactSnapshot.docs.isNotEmpty
          ? contactSnapshot.docs.first.data()
          : {};

      // 4️⃣ Get sensor data from Realtime Database
      final sensorSnapshot = await FirebaseDatabase.instance
          .ref()
          .child('prediction_sensor_data')
          .once();

      final sensorData = sensorSnapshot.snapshot.value as Map?;
      final double? latitude =
          double.tryParse(sensorData?['Latitude']?.toString() ?? '');
      final double? longitude =
          double.tryParse(sensorData?['Longitude']?.toString() ?? '');
      final double? speed =
          double.tryParse(sensorData?['Speed']?.toString() ?? '');

      final String locationUrl = (latitude != null && longitude != null)
          ? "https://www.google.com/maps/search/?api=1&query=$latitude,$longitude"
          : "N/A";

      // 5️⃣ Save report to Firestore
      await firestore.collection('accident_reports').add({
        'full_name': docData['full_name'] ?? '',
        'email': docData['email'] ?? '',
        'nic': docData['nic'] ?? '',
        'vehicle_number': docData['vehicle_number'] ?? '',
        'blood_group': docData['blood_group'] ?? '',
        'medical_notes': docData['medical_notes'] ?? '',
        'owner_name': contactData['owner_name'] ?? '',
        'number': contactData['number'] ?? '',
        'latitude': latitude,
        'longitude': longitude,
        'speed': speed,
        'location_url': locationUrl,
        'timestamp': FieldValue.serverTimestamp(),
      });

      print("✅ Accident report saved to Firestore.");
    } catch (e, stack) {
      print("❌ Error saving accident report: $e");
      print(stack);
    }
  }
}
