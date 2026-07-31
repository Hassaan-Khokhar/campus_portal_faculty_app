import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'faculty_login_page.dart';
import 'providers/faculty_auth_provider.dart';
import 'providers/faculty_dashboard_provider.dart';
import 'providers/faculty_lost_found_provider.dart';
import 'providers/faculty_timetable_provider.dart';
import 'providers/notice_provider.dart';
import 'supabaseconfig.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.annonKey,
  );

  runApp(MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => FacultyAuthProvider()),
    ChangeNotifierProvider(create: (_) => FacultyDashboardProvider()),
    ChangeNotifierProvider(create: (_) => NoticeProvider()),
    ChangeNotifierProvider(create: (_) => FacultyLostFoundProvider()),
    ChangeNotifierProvider(create: (_) => FacultyTimetableProvider()),
  ],
  child: const FacultyApp(),
),
);
}


class FacultyApp extends StatelessWidget {
  const FacultyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Faculty Theme: Teal
    const Color facultyColor = Color(0xFF00897B);

    return MaterialApp(
      title: 'Campus Portal Faculty',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: facultyColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: facultyColor,
          primary: facultyColor,
          secondary: const Color(0xFF00695C),
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey[50],
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: facultyColor, width: 2),
          ),
          floatingLabelStyle: const TextStyle(color: facultyColor),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: facultyColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      home: const FacultyLoginPage(),
    );
  }
}