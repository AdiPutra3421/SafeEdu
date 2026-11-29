import 'package:flutter/material.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/technician_main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.instance.restoreSession();
  runApp(const SafeEduTechnicianApp());
}

class SafeEduTechnicianApp extends StatelessWidget {
  const SafeEduTechnicianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SafeEdu Teknisi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: AuthService.instance.isLoggedIn
          ? const TechnicianMainShell()
          : const LoginScreen(),
    );
  }
}
