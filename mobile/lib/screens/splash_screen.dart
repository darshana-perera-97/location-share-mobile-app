import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToMap();
  }

  _navigateToMap() async {
    // Wait for splash screen animation
    await Future.delayed(const Duration(milliseconds: 2000));
    
    if (mounted) {
      // Navigate to home page (which shows the map)
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06D572), // #06d572 - green background
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App Icon or Logo placeholder
            const Icon(
              Icons.location_on,
              size: 100,
              color: Color(0xFF142328), // #142328 - dark color
            ),
            const SizedBox(height: 30),
            // App Name
            const Text(
              'Location Share',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Color(0xFF142328), // #142328 - dark color
              ),
            ),
            const SizedBox(height: 50),
            // Loading Indicator
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF142328)), // #142328 - dark color
            ),
          ],
        ),
      ),
    );
  }
}

