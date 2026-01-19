import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';

class FacultyAuthProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  bool _isLoading = false;
  bool get isLoading => _isLoading;
  // ... existing imports and class definition ...

  // --- LOGIN FACULTY ---
  Future<String?> loginFaculty(String facultyId, String password) async {
    try {
      _setLoading(true);

      // 1. Check if Faculty ID exists in the public table
      final data = await _supabase
          .from('faculty')
          .select('email, status')
          .eq('faculty_id', facultyId)
          .maybeSingle();

      if (data == null) {
        return "Record not found. Please register first.";
      }

      final String email = data['email'];
      final String status = data['status'] ?? 'email_awaiting';

      // 2. Check Status Permissions BEFORE checking password
      // This saves API calls and gives better feedback
      if (status == 'email_awaiting') {
        return "Please verify your email address before logging in.";
      }
      if (status == 'pending') {
        return "Your account is currently pending Admin approval. Please wait.";
      }
      if (status == 'rejected') {
        return "Your registration request was rejected by the Admin.";
      }

      // 3. Attempt Login (Only if status is approved)
      final AuthResponse res = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (res.user == null) {
        return "Login failed. Please try again.";
      }

      return null; // Success (No error message)

    } on AuthException catch (e) {
      if (e.message.contains("Invalid login credentials")) {
        return "Invalid password.";
      }
      return "Login Error: ${e.message}";
    } catch (e) {
      return "An error occurred: $e";
    } finally {
      _setLoading(false);
    }
  }

  // --- REGISTER FACULTY ---
  Future<String?> registerFaculty({
    required String name,
    required String facultyId,
    required String department,
    required String email,
    required String password,
    required Uint8List? imageBytes,
  }) async {
    try {
      _setLoading(true);

      // 1. UNIQUE CHECK: Check if Faculty ID already exists in Database
      final existingFaculty = await _supabase
          .from('faculty')
          .select('faculty_id')
          .eq('faculty_id', facultyId)
          .maybeSingle();

      if (existingFaculty != null) {
        return "Faculty ID '$facultyId' is already registered.";
      }

      // 2. CHECK EMAIL UNIQUENESS
      // (Optional but good practice, though Auth handles this too)
      final existingEmail = await _supabase
          .from('faculty')
          .select('email')
          .eq('email', email)
          .maybeSingle();

      if (existingEmail != null) {
        return "Email '$email' is already registered.";
      }

      // 3. VALIDATE IMAGE
      if (imageBytes == null) return "Please upload your Faculty ID Card.";

      // 4. UPLOAD ID CARD IMAGE
      // Clean ID for filename (safe characters only)
      final String safeFilenameId = facultyId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
      final String fileName = '${safeFilenameId}.jpg';
      String idCardUrl = "";

      try {
        await _supabase.storage.from('faculty_id_cards').uploadBinary(
          fileName,
          imageBytes,
          fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
        );
        idCardUrl = _supabase.storage.from('faculty_id_cards').getPublicUrl(fileName);
      } catch (e) {
        debugPrint("Image Upload Error: $e");
        return "Failed to upload ID Card image. Check internet connection.";
      }

      // 5. SIGN UP (Create Auth User + Trigger Faculty Insert)
      final AuthResponse res = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'role': 'faculty', // CRITICAL: Tells DB Trigger to use 'faculty' table
          'full_name': name,
          'faculty_id': facultyId,
          'department': department,
          'id_card_url': idCardUrl,
          'designation': 'Faculty Member', // Default designation
        },
      );

      if (res.user == null) return "Registration failed. Please try again.";

      return null; // Success

    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains("already registered")) {
        return "This email is already registered.";
      }
      return "Error: ${e.message}";
    } catch (e) {
      return "An unexpected error occurred: $e";
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  // --- PASSWORD RESET FLOW ---

  // Step 1: Send OTP to Email
  Future<String?> sendPasswordResetOtp(String email) async {
    try {
      _setLoading(true);
      await _supabase.auth.resetPasswordForEmail(email);
      return null; // Success
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return "An unexpected error occurred.";
    } finally {
      _setLoading(false);
    }
  }

  // Step 2: Verify OTP
  Future<String?> verifyRecoveryOtp(String email, String token) async {
    try {
      _setLoading(true);
      
      final res = await _supabase.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.recovery,
      );

      if (res.session == null) return "Invalid OTP or Session expired.";
      
      return null; // Success
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return "Verification failed.";
    } finally {
      _setLoading(false);
    }
  }

  // Step 3: Update Password
  Future<String?> updatePassword(String newPassword) async {
    try {
      _setLoading(true);
      
      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      
      return null; // Success
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return "Update failed.";
    } finally {
      _setLoading(false);
    }
  }
}