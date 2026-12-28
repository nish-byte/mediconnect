import 'package:flutter/material.dart';
import 'screens/auth_screens.dart';
import 'services/app_service.dart';
import 'theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'services/notification_service.dart';

final appNavigatorKey = GlobalKey<NavigatorState>();


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('STARTUP 1: Flutter initialized');

  try {
    await Firebase.initializeApp();
    debugPrint('STARTUP 2: Firebase initialized');

    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );
    debugPrint('STARTUP 3: Background handler registered');

    await NotificationService.instance.initialize();
    debugPrint('STARTUP 4: Notifications initialized');

    await AppService.instance.initialize();
    debugPrint('STARTUP 5: App service initialized');
  } catch (e, stack) {
    debugPrint('STARTUP ERROR: $e');
    debugPrintStack(stackTrace: stack);
  }

  debugPrint('STARTUP 6: Launching app');
  runApp(const MediConnectApp());
}

class MediConnectApp extends StatelessWidget {
  const MediConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'MediConnect',
      theme: AppTheme.data,
      home: const SplashScreen(),
      routes: {
        '/roles': (context) => const RoleSelectionScreen(),
      },
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.medical_services_rounded, color: Colors.white, size: 72),
            SizedBox(height: 18),
            Text(
              'MediConnect',
              style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text('Your Health Partner', style: TextStyle(color: Color(0xFFDCEEFF), fontSize: 18)),
          ],
        ),
      ),
    );
  }
}

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MediConnect')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Choose Your Role', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                const SizedBox(height: 40),
                _RoleButton(
                  icon: Icons.person,
                  label: 'Patient',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen(role: 'patient'))),
                ),
                const SizedBox(height: 22),
                _RoleButton(
                  icon: Icons.medical_services,
                  label: 'Doctor',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen(role: 'doctor'))),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _RoleButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 64,
      child: FilledButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontSize: 19)),
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.lavender,
          foregroundColor: const Color(0xFF7254A5),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        ),
      ),
    );
  }
}
