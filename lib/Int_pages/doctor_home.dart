import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:untitled1/AllReportsPage.dart';
import 'package:untitled1/CurrentAccidentNotificationPage.dart';
import 'package:untitled1/Ex_pages/doclogin.dart';

class DoctorHome extends StatefulWidget {
  const DoctorHome({super.key});

  @override
  State<DoctorHome> createState() => _DoctorHomeState();
}

class _DoctorHomeState extends State<DoctorHome> {
  final DatabaseReference predictionRef =
      FirebaseDatabase.instance.ref().child('prediction');
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  Map<String, dynamic>? userReport;

  @override
  void initState() {
    super.initState();
    _startListeningToPrediction();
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
      if (status != null && status.toLowerCase() == 'accident') {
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
              final docData = querySnapshot.docs.first.data();
              setState(() {
                userReport = docData;
              });
              print("User report loaded: $userReport");
            } else {
              print("No user found with email: $userEmail");
            }
          } else {
            print("User email not found in current_device_user node");
          }
        } catch (e) {
          print("Error fetching user report: $e");
        }
      }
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
        MaterialPageRoute(builder: (context) => DoctorLoginApp()),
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
                                color: Colors.redAccent),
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

// Reusable Expandable FAB widget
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
