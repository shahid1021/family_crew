import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'services/app_state.dart';
import 'services/supabase_backend.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseBackend.instance.initialize();
  AppState();
  await AppState().loadFromBackend();
  runApp(const FamilyCrewApp());
}

class FamilyCrewApp extends StatelessWidget {
  const FamilyCrewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Family Crew',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
