import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/slot_model.dart';

class FacultyTimetableProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  // Weekly schedule: day -> list of slots
  Map<String, List<SlotData>> _weeklySchedule = {
    "Mon": [],
    "Tue": [],
    "Wed": [],
    "Thu": [],
    "Fri": [],
  };

  Map<String, List<SlotData>> get weeklySchedule => _weeklySchedule;

  // --- 1. LOAD SCHEDULE FROM SUPABASE ---
  Future<void> loadSchedule() async {
    try {
      _isLoading = true;
      notifyListeners();

      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final data = await _supabase
          .from('faculty_timetable')
          .select()
          .eq('faculty_auth_id', user.id)
          .order('slot_order', ascending: true);

      // Reset schedule
      _weeklySchedule = {
        "Mon": [],
        "Tue": [],
        "Wed": [],
        "Thu": [],
        "Fri": [],
      };

      // Group rows by day
      for (final row in data) {
        final String day = row['day'] ?? '';
        if (_weeklySchedule.containsKey(day)) {
          _weeklySchedule[day]!.add(SlotData.fromJson(row));
        }
      }
    } catch (e) {
      debugPrint("Error loading timetable: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- 2. SAVE ENTIRE SCHEDULE TO SUPABASE ---
  // Strategy: Delete all existing slots for this user, then insert the new ones.
  // This is the simplest approach for a schedule editor where the user edits
  // everything at once and hits SAVE.
  Future<String?> saveSchedule(Map<String, List<SlotData>> schedule) async {
    try {
      _isSaving = true;
      notifyListeners();

      final user = _supabase.auth.currentUser;
      if (user == null) return "User not logged in";

      // Enforce max 8 slots per day
      for (final entry in schedule.entries) {
        if (entry.value.length > 8) {
          return "Maximum 8 slots allowed per day (${entry.key} has ${entry.value.length})";
        }
      }

      // Step 1: Delete all existing slots for this user
      await _supabase
          .from('faculty_timetable')
          .delete()
          .eq('faculty_auth_id', user.id);

      // Step 2: Build all rows to insert
      final List<Map<String, dynamic>> rows = [];
      for (final day in schedule.keys) {
        final slots = schedule[day] ?? [];
        for (int i = 0; i < slots.length; i++) {
          rows.add(slots[i].toJson(
            facultyAuthId: user.id,
            day: day,
            slotOrder: i,
          ));
        }
      }

      // Step 3: Insert all rows (only if there are any)
      if (rows.isNotEmpty) {
        await _supabase.from('faculty_timetable').insert(rows);
      }

      // Update local state
      _weeklySchedule = Map.from(schedule);
      
      return null; // Success
    } catch (e) {
      debugPrint("Error saving timetable: $e");
      return "Failed to save timetable: $e";
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
