import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'AllReportsPage.dart' show AllReportsPage;

class CurrentAccidentNotificationPage extends StatefulWidget {
  const CurrentAccidentNotificationPage({super.key});

  @override
  State<CurrentAccidentNotificationPage> createState() =>
      _CurrentAccidentNotificationPageState();
}

class _CurrentAccidentNotificationPageState
    extends State<CurrentAccidentNotificationPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  DocumentSnapshot<Map<String, dynamic>>? _latestReport;
  bool _isLoading = true;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  @override
  void initState() {
    super.initState();
    _listenToLatestAccident();
  }

  void _listenToLatestAccident() {
    _subscription = firestore
        .collection('accident_reports')
        .orderBy('timestamp', descending: true) // Ensure you store a timestamp
        .limit(1)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _latestReport = snapshot.docs.first;
          _isLoading = false;
        });
      } else {
        setState(() {
          _latestReport = null;
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Widget _buildAccidentCard() {
    if (_latestReport == null) {
      return const Center(
        child: Text(
          "No current accident reports.",
          style: TextStyle(fontSize: 16),
        ),
      );
    }

    final data = _latestReport!.data()!;

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Current Accident Report",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            Text("Full Name: ${data['full_name'] ?? 'N/A'}"),
            Text("Vehicle Number: ${data['vehicle_number'] ?? 'N/A'}"),
            const SizedBox(height: 8),
            if (data['location_url'] != null && data['location_url'] != '')
              InkWell(
                onTap: () {
                  // You can open Google Maps or a browser with the location URL
                  // For example, using url_launcher package
                },
                child: Text(
                  "Location Link",
                  style: TextStyle(
                      color: Colors.blue, decoration: TextDecoration.underline),
                ),
              ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const AllReportsPage()),
                );
              },
              child: const Text("View All Reports"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Current Accident Notifications"),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildAccidentCard(),
    );
  }
}
