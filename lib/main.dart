import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:untitled1/Ex_pages/userlogin.dart';
import 'package:untitled1/Ex_pages/adminlogin.dart';
import 'package:untitled1/Int_pages/home.dart';
import 'package:untitled1/Int_pages/profile.dart';
import 'package:untitled1/Int_pages/contact.dart';
import 'package:untitled1/Int_pages/about.dart';
import 'package:untitled1/services/prediction_listener_service.dart';

// Global key for navigation
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  PredictionListenerService().startListening();

  runApp(const LoginPageApp());
}

class LoginPageApp extends StatelessWidget {
  const LoginPageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey, // 🔹 Attach global navigator key
      debugShowCheckedModeBanner: false,
      home: const AuthGate(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/home': (context) => const HomeScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/contact': (context) => const ContactScreen(),
        '/about': (context) => const AboutScreen(),
        '/policelogin': (context) => const PoliceLoginApp(),
      },
    );
  }
}
