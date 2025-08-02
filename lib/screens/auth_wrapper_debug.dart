import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../providers/auth_provider.dart';
import 'landing_screen.dart';
import 'main_navigation_screen.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  User? currentUser;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    // Check current user
    currentUser = FirebaseAuth.instance.currentUser;

    // Listen to auth state changes
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      print('🔥 Auth state changed: ${user?.email ?? 'null'}');
      if (mounted) {
        setState(() {
          currentUser = user;
          isLoading = false;
        });
      }
    });

    // Set initial loading to false after a short delay
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    print(
        '🏗️ AuthWrapper building - isLoading: $isLoading, user: ${currentUser?.email ?? 'null'}');

    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
              ),
              SizedBox(height: 20),
              Text(
                'Initializing...',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (currentUser != null) {
      print('✅ User authenticated, showing MainNavigationScreen');
      return const MainNavigationScreen();
    }

    print('❌ User not authenticated, showing LandingScreen');
    return const LandingScreen();
  }
}
