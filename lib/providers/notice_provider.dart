import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/notice_model.dart';
// --- PROVIDER LOGIC ---
class NoticeProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  List<Notice> _notices = [];
  List<Notice> get notices => _notices;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Fetch notices based on audience
  // if fetchFacultyOnly is true, gets is_faculty_only = true
  // if false, gets is_faculty_only = false (General Notices)
  Future<void> fetchNotices({bool fetchFacultyOnly = false}) async {
    try {
      _isLoading = true;
      notifyListeners();

      final response = await _supabase
          .from('notices')
          .select()
          .eq('is_faculty_only', fetchFacultyOnly) // Filter DB side
          .order('date_posted', ascending: false); // Newest first

      _notices = (response as List).map((data) => Notice.fromJson(data)).toList();

    } catch (e) {
      debugPrint("Error fetching notices: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}