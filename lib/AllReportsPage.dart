import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:url_launcher/url_launcher.dart';

class AllReportsPage extends StatefulWidget {
  const AllReportsPage({super.key});

  @override
  State<AllReportsPage> createState() => _AllReportsPageState();
}

class _AllReportsPageState extends State<AllReportsPage> {
  String? userEmail;

  @override
  void initState() {
    super.initState();
    _loadCurrentUserEmail();
  }

  // Load current user's email from Firebase Realtime Database
  Future<void> _loadCurrentUserEmail() async {
    try {
      final emailSnapshot = await FirebaseDatabase.instance
          .ref()
          .child('current_device_user')
          .child('email')
          .once();

      setState(() {
        userEmail = emailSnapshot.snapshot.value?.toString();
      });
    } catch (e) {
      print('Error loading user email: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (userEmail == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final reportsStream = FirebaseFirestore.instance
        .collection('accident_reports')
        .where('email', isEqualTo: userEmail)
        .orderBy('timestamp', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text('My Accident Reports')),
      body: StreamBuilder<QuerySnapshot>(
        stream: reportsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
                child: Text('Error loading reports: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No accident reports found.'));
          }

          final reports = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: reports.length,
            itemBuilder: (context, index) {
              final data = reports[index].data()! as Map<String, dynamic>;

              final timestamp = data['timestamp'];
              final lat = data['latitude']?.toString() ?? 'N/A';
              final lon = data['longitude']?.toString() ?? 'N/A';
              final speed = data['speed']?.toString() ?? 'N/A';
              final locationUrl = data['location_url'];

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '🚨 Accident Detected',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Text(
                          'Timestamp: ${timestamp != null ? (timestamp as Timestamp).toDate().toString() : 'N/A'}'),
                      const Divider(height: 20),
                      Text('Email: ${data['email'] ?? 'N/A'}'),
                      Text('Full Name: ${data['full_name'] ?? 'N/A'}'),
                      Text('NIC: ${data['nic'] ?? 'N/A'}'),
                      Text(
                          'Vehicle Number: ${data['vehicle_number'] ?? 'N/A'}'),
                      Text('Blood Group: ${data['blood_group'] ?? 'N/A'}'),
                      Text('Medical Notes: ${data['medical_notes'] ?? 'N/A'}'),
                      Text('Owner Name: ${data['owner_name'] ?? 'N/A'}'),
                      Text('Contact Number: ${data['number'] ?? 'N/A'}'),
                      const SizedBox(height: 10),
                      Text('Latitude: $lat'),
                      Text('Longitude: $lon'),
                      Text('Speed: $speed km/s'),
                      if (locationUrl != null)
                        TextButton.icon(
                          onPressed: () async {
                            final uri = Uri.parse(locationUrl);
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri,
                                  mode: LaunchMode.externalApplication);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Could not open Google Maps')),
                              );
                            }
                          },
                          icon: const Icon(Icons.location_on),
                          label: const Text('Open in Google Maps'),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
