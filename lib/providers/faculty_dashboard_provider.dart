import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

class FacultyDashboardProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  // Upload progress tracking
  bool _isUploading = false;
  bool get isUploading => _isUploading;

  double _uploadProgress = 0.0;
  double get uploadProgress => _uploadProgress;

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

  // --- 1. LOAD DATA ---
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

  // --- 2. UPLOAD / UPDATE PROFILE PHOTO ---
  // Uses uploadBinary() on ALL platforms for reliability.
  Future<void> uploadProfilePicture(XFile image, BuildContext context) async {
    try {
      _isUploading = true;
      _uploadProgress = 0.0;
      notifyListeners();

      final user = _supabase.auth.currentUser;
      if (user == null) throw "User not logged in";

      final String fileName = '${user.id}.jpg';

      // Step 1: Read bytes (works on web + mobile)
      _uploadProgress = 0.2;
      notifyListeners();

      final bytes = await image.readAsBytes();

      _uploadProgress = 0.5;
      notifyListeners();

      // Step 2: Upload using uploadBinary (universal, reliable)
      await _supabase.storage.from('faculty_pfp').uploadBinary(
        fileName,
        bytes,
        fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
      );

      _uploadProgress = 0.8;
      notifyListeners();

      // Step 3: Get public URL (clean, without cache buster)
      final String imageUrl = _supabase.storage.from('faculty_pfp').getPublicUrl(fileName);

      // Step 4: Store CLEAN URL in DB (no cache buster in DB)
      await _supabase.from('faculty').update({
        'pfp_url': imageUrl
      }).eq('auth_id', user.id);

      // Step 5: Update local state with cache buster for display
      _pfpUrl = "$imageUrl?t=${DateTime.now().millisecondsSinceEpoch}";

      _uploadProgress = 1.0;
      notifyListeners();

      // Brief delay to show 100% before hiding
      await Future.delayed(const Duration(milliseconds: 400));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Profile picture updated!"),
            backgroundColor: Colors.green,
          ),
        );
      }

    } catch (e) {
      debugPrint("Upload Error: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Upload failed: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _isUploading = false;
      _uploadProgress = 0.0;
      notifyListeners();
    }
  }

  // --- 3. DELETE PROFILE PHOTO ---
  Future<void> deleteProfilePicture(BuildContext context) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      // 1. Delete the file from storage bucket
      final String fileName = '${user.id}.jpg';
      await _supabase.storage.from('faculty_pfp').remove([fileName]);

      // 2. Clear reference from DB
      await _supabase
          .from('faculty')
          .update({'pfp_url': null})
          .eq('auth_id', user.id);

      // 3. Update local state
      _pfpUrl = null;
      notifyListeners();

      if (context.mounted) {
        if (Navigator.canPop(context)) Navigator.pop(context); // Close sheet
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile photo removed.")),
        );
      }

    } catch (e) {
      debugPrint("Error deleting: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to delete photo."), backgroundColor: Colors.red),
        );
      }
    }
  }

  // --- LOGOUT ---
  Future<void> signOut(BuildContext context) async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      debugPrint("Sign out error: $e");
    }
  }
}