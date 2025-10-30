// lib/services/alert_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

Future<void> sendNumbersToESP() async {
  final uid = FirebaseAuth.instance.currentUser!.uid;

  final snapshot = await FirebaseFirestore.instance
      .collection('contact')
      .where('uid', isEqualTo: uid)
      .orderBy('order')
      .get();

  final numbers = snapshot.docs.map((doc) => doc['number'].toString()).toList();
  final payload = numbers.join(',');

  final uri = Uri.parse('http://192.168.4.1/alert');

  try {
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'data': payload},
    );

    if (response.statusCode == 200) {
      print("✅ Sent to ESP32: $payload");
    } else {
      print("❌ Failed to send: ${response.statusCode}");
    }
  } catch (e) {
    print("⚠️ Error: $e");
  }
}
