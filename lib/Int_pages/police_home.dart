import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:untitled1/AllReportsPage.dart';
import 'package:untitled1/CurrentAccidentNotificationPage.dart';
import 'package:untitled1/Ex_pages/adminlogin.dart';

class PoliceHome extends StatefulWidget {
  const PoliceHome({super.key});

  @override
  State<PoliceHome> createState() => _PoliceHomeState();
}

class _PoliceHomeState extends State<PoliceHome> {
  final DatabaseReference predictionRef =
      FirebaseDatabase.instance.ref().child('prediction');
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  Map<String, dynamic>? userReport;
  String? _lastStatus;

  @override
  void initState() {
    super.initState();
    _startListeningToPrediction();
    _listenToLatestAccidentReport();
  }

  void _startListeningToPrediction() {
    predictionRef.onValue.listen((event) async {
      final data = event.snapshot.value;
      if (data == null) return;

      Map<dynamic, dynamic>? predictionData;
      if (data is Map) {
        predictionData = Map<dynamic, dynamic>.from(data);
      }

      if (predictionData == null) return;

      final String? status = predictionData['status']?.toString();
      final double? timestamp =
          double.tryParse(predictionData['timestamp']?.toString() ?? '');

      if (_lastStatus != 'Accident' &&
          status != null &&
          status.toLowerCase() == 'accident') {
        _lastStatus = 'Accident';

        try {
          final userEmailSnapshot = await FirebaseDatabase.instance
              .ref()
              .child('current_device_user')
              .child('email')
              .once();

          final String? userEmail =
              userEmailSnapshot.snapshot.value?.toString();

          if (userEmail != null) {
            final querySnapshot = await firestore
                .collection('safemate')
                .where('email', isEqualTo: userEmail)
                .limit(1)
                .get();

            if (querySnapshot.docs.isNotEmpty) {
              final userDoc = querySnapshot.docs.first;
              final docData = userDoc.data();
              final userId = userDoc.id;

              final contactSnapshot = await firestore
                  .collection('contact')
                  .where('uid', isEqualTo: userId)
                  .limit(1)
                  .get();

              final contactData = contactSnapshot.docs.isNotEmpty
                  ? contactSnapshot.docs.first.data()
                  : {};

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

              setState(() {
                userReport = {
                  ...docData,
                  'owner_name': contactData['owner_name'] ?? '',
                  'number': contactData['number'] ?? '',
                  'latitude': latitude?.toStringAsFixed(6) ?? 'N/A',
                  'longitude': longitude?.toStringAsFixed(6) ?? 'N/A',
                  'speed': speed?.toStringAsFixed(2) ?? 'N/A',
                  'location_url': locationUrl,
                };
              });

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
                'timestamp': timestamp != null
                    ? Timestamp.fromMillisecondsSinceEpoch(
                        (timestamp * 1000).toInt())
                    : FieldValue.serverTimestamp(),
              });

              print("Accident report with location saved to Firestore.");
            } else {
              print("No user found with email: $userEmail");
            }
          } else {
            print("User email not found in current_device_user node");
          }
        } catch (e) {
          print("Error fetching user or saving accident report: $e");
        }
      }

      if (status != null && status.toLowerCase() == 'normal') {
        _lastStatus = 'Normal';
      }
    });
  }

  void _listenToLatestAccidentReport() {
    firestore
        .collection('accident_reports')
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();

        setState(() {
          userReport = {
            'full_name': data['full_name']?.toString() ?? '',
            'email': data['email']?.toString() ?? '',
            'nic': data['nic']?.toString() ?? '',
            'vehicle_number': data['vehicle_number']?.toString() ?? '',
            'blood_group': data['blood_group']?.toString() ?? '',
            'medical_notes': data['medical_notes']?.toString() ?? '',
            'owner_name': data['owner_name']?.toString() ?? '',
            'number': data['number']?.toString() ?? '',
            'latitude': (data['latitude'] != null)
                ? data['latitude'].toString()
                : 'N/A',
            'longitude': (data['longitude'] != null)
                ? data['longitude'].toString()
                : 'N/A',
            'speed': (data['speed'] != null) ? data['speed'].toString() : 'N/A',
            'location_url': data['location_url']?.toString() ?? 'N/A',
          };
        });
      }
    }, onError: (error) {
      print('Error listening to accident_reports: $error');
    });
  }

  Future<void> _logout(BuildContext context) async {
    final bool? confirmLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmLogout ?? false) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => PoliceLoginApp()),
        (route) => false,
      );
    }
  }

  Widget _buildReportRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          Expanded(
            child: Text(
              value ?? 'N/A',
              style: const TextStyle(fontSize: 18),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _onCheckReportsPressed() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => const AllReportsPage(),
    ));
  }

  void _onNotificationsPressed() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => const CurrentAccidentNotificationPage(),
    ));
  }

  Future<void> _launchMap(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      throw 'Could not launch $url';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'SafeMate',
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.bold,
            color: Colors.black45,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.greenAccent, Colors.blueAccent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.greenAccent, Colors.blueAccent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: userReport == null
                ? const Text(
                    'Monitoring for accidents...',
                    style: TextStyle(
                      fontSize: 24,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : Card(
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Latest Accident Report',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.redAccent,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildReportRow('Full Name',
                              userReport!['full_name']?.toString()),
                          _buildReportRow(
                              'Email', userReport!['email']?.toString()),
                          _buildReportRow(
                              'NIC', userReport!['nic']?.toString()),
                          _buildReportRow('Vehicle Number',
                              userReport!['vehicle_number']?.toString()),
                          _buildReportRow('Blood Group',
                              userReport!['blood_group']?.toString()),
                          _buildReportRow('Medical Notes',
                              userReport!['medical_notes']?.toString()),
                          _buildReportRow('Owner Name',
                              userReport!['owner_name']?.toString()),
                          _buildReportRow('Contact Number',
                              userReport!['number']?.toString()),
                          _buildReportRow(
                              'Latitude', userReport!['latitude']?.toString()),
                          _buildReportRow('Longitude',
                              userReport!['longitude']?.toString()),
                          _buildReportRow(
                              'Speed (km/h)', userReport!['speed']?.toString()),
                          const SizedBox(height: 10),
                          GestureDetector(
                            onTap: () {
                              final url = userReport!['location_url'];
                              if (url != null && url != 'N/A') {
                                _launchMap(url);
                              }
                            },
                            child: const Text(
                              'Open Location in Google Maps',
                              style: TextStyle(
                                color: Colors.blue,
                                decoration: TextDecoration.underline,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
      floatingActionButton: ExpandableFab(
        distance: 100.0,
        children: [
          FloatingActionButton.extended(
            heroTag: 'reports',
            onPressed: _onCheckReportsPressed,
            label: const Text('Check Reports'),
            icon: const Icon(Icons.list),
          ),
          FloatingActionButton.extended(
            heroTag: 'notifications',
            onPressed: _onNotificationsPressed,
            label: const Text('Notifications'),
            icon: const Icon(Icons.notifications),
          ),
        ],
      ),
    );
  }
}

class ExpandableFab extends StatelessWidget {
  final double distance;
  final List<Widget> children;

  const ExpandableFab({
    super.key,
    required this.distance,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return _ExpandableFabWidget(distance: distance, children: children);
  }
}

class _ExpandableFabWidget extends StatefulWidget {
  final double distance;
  final List<Widget> children;

  const _ExpandableFabWidget({
    required this.distance,
    required this.children,
  });

  @override
  State<_ExpandableFabWidget> createState() => _ExpandableFabWidgetState();
}

class _ExpandableFabWidgetState extends State<_ExpandableFabWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _expandAnimation;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 250));
    _expandAnimation = CurvedAnimation(
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
      parent: _controller,
    );
  }

  void _toggle() {
    setState(() {
      _open = !_open;
      _open ? _controller.forward() : _controller.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          if (_open)
            ...List.generate(widget.children.length, (i) {
              final child = widget.children[i];
              return AnimatedBuilder(
                animation: _expandAnimation,
                builder: (context, child) {
                  final offset = Offset(
                    0,
                    -(widget.distance * (i + 1)) * _expandAnimation.value,
                  );
                  return Positioned(
                    right: 16,
                    bottom: 16,
                    child: Transform.translate(
                      offset: offset,
                      child: FadeTransition(
                        opacity: _expandAnimation,
                        child: child,
                      ),
                    ),
                  );
                },
                child: child,
              );
            }),
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              onPressed: _toggle,
              child: Icon(_open ? Icons.close : Icons.menu),
            ),
          ),
        ],
      ),
    );
  }
}
