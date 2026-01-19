import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FacultyDashboardProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  // Profile Data
  String _name = "Loading...";
  String _facultyId = "";
  String _dept = "";
  String _designation = "";
  String? _pfpUrl;

  // Getters
  String get name => _name;
  String get facultyId => _facultyId;
  String get dept => _dept;
  String get designation => _designation;
  String? get pfpUrl => _pfpUrl;

  // --- LOAD DATA ---
  Future<void> loadFacultyData() async {
    try {
      _isLoading = true;
      notifyListeners();

      final user = _supabase.auth.currentUser;
      if (user == null) return;

      // Fetch details from 'faculty' table using the Auth ID
      final data = await _supabase
          .from('faculty')
          .select('full_name, faculty_id, department, designation, pfp_url')
          .eq('auth_id', user.id)
          .maybeSingle();

      if (data != null) {
        _name = data['full_name'] ?? "Faculty Member";
        _facultyId = data['faculty_id'] ?? "N/A";
        _dept = data['department'] ?? "General";
        _designation = data['designation'] ?? "Staff";
        
        // Add cache buster to image URL if it exists
        String? rawUrl = data['pfp_url'];
        if (rawUrl != null && rawUrl.isNotEmpty) {
          _pfpUrl = "$rawUrl?t=${DateTime.now().millisecondsSinceEpoch}";
        } else {
          _pfpUrl = null;
        }
      }
    } catch (e) {
      debugPrint("Error loading faculty dashboard: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- LOGOUT ---
  Future<void> signOut(BuildContext context) async {
    try {
      await _supabase.auth.signOut();
      // Optional: Clear shared preferences if you use them
    } catch (e) {
      debugPrint("Sign out error: $e");
    }
  }
}