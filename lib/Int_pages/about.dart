import 'package:flutter/material.dart';
import 'common_layout.dart'; // Import the CommonLayout widget

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CommonLayout(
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center, // Vertically center content
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center, // Center vertically in scroll
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text(
                        'Smart Alert System',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 40),

                      // Description card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white24, width: 1),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'System Overview',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'The Smart Alert System with IoT for Enhanced Safety and Response is designed '
                              'to detect vehicle accidents in real time using sensor data from accelerometers, '
                              'gyroscopes, and GPS. The system integrates Machine Learning to improve detection '
                              'accuracy and reduce false positives.',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white70,
                                height: 1.5,
                              ),
                              textAlign: TextAlign.justify,
                            ),
                            SizedBox(height: 15),
                            Text(
                              'Alert Process',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'When a potential accident is detected, users are given a 15-second window to cancel '
                              'the alert if it’s a false alarm. If no cancellation is made, the system automatically sends '
                              'the vehicle’s location and details to family members, police, hospitals, and insurance companies.',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white70,
                                height: 1.5,
                              ),
                              textAlign: TextAlign.justify,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Footer - stays at bottom
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                '© ${DateTime.now().year} Ruchira Kavinda',
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white60,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
      selectedIndex: 3, // Index for "About" in the bottom navigation bar
    );
  }
}
