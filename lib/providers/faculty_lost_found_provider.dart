import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';

class FacultyLostFoundProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<Map<String, dynamic>> _items = []; // Public items
  List<Map<String, dynamic>> get items => _items;

  List<Map<String, dynamic>> _myItems = []; // My Requests
  List<Map<String, dynamic>> get myItems => _myItems;

  // --- 1. FETCH PUBLIC ITEMS ---
  Future<void> fetchItems() async {
    try {
      _isLoading = true;
      notifyListeners();

      final data = await _supabase
          .from('lost_found_items')
          .select()
          .eq('status', 'approved') // Only show approved in public feed
          .order('created_at', ascending: false);
      
      _items = List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint("Error fetching items: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- 2. FETCH MY ITEMS (NEW) ---
  Future<void> fetchMyItems() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final data = await _supabase
          .from('lost_found_items')
          .select()
          .eq('reported_by', user.id) // Filter by current user ID
          .order('created_at', ascending: false);
      
      _myItems = List<Map<String, dynamic>>.from(data);
      notifyListeners();
    } catch (e) {
      debugPrint("Error fetching my items: $e");
    }
  }

  // --- 3. REPORT ITEM ---
  Future<String?> reportItem({
    required String title,
    required String description,
    required String location,
    required String contactName,
    required String contactPhone,
    required bool isLost,
    required DateTime date,
    required List<Uint8List> images,
  }) async {
    try {
      _setLoading(true);
      final user = _supabase.auth.currentUser;
      if (user == null) throw "User not logged in";

      // Upload Images
      List<String> imageUrls = [];
      for (var i = 0; i < images.length; i++) {
        final String path = 'items/${user.id}/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
        await _supabase.storage.from('lost_found_images').uploadBinary(
          path, images[i], fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true));
        final url = _supabase.storage.from('lost_found_images').getPublicUrl(path);
        imageUrls.add(url);
      }

      // Insert Data
      await _supabase.from('lost_found_items').insert({
        'title': title,
        'description': description,
        'location': location,
        'type': isLost ? 'lost' : 'found',
        'contact_name': contactName,
        'contact_number': contactPhone, 
        'date_reported': date.toIso8601String(),
        'image_urls': imageUrls, 
        'reported_by': user.id,
        'status': 'pending', 
      });

      await fetchItems();
      await fetchMyItems(); // Refresh my list too
      return null; 
    } catch (e) {
      return e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // --- 4. DELETE ITEM (NEW) ---
  Future<bool> deleteItem(dynamic itemId) async {
    try {
      // Find local item to get image URLs
      final itemToDelete = _myItems.firstWhere((item) => item['id'] == itemId, orElse: () => {});

      if (itemToDelete.isNotEmpty) {
        final List<dynamic>? urls = itemToDelete['image_urls'];
        if (urls != null && urls.isNotEmpty) {
          final List<String> pathsToDelete = [];
          for (String url in urls) {
            if (url.contains('/lost_found_images/')) {
              String path = url.split('/lost_found_images/').last;
              if (path.contains('?')) path = path.split('?').first;
              path = Uri.decodeComponent(path);
              pathsToDelete.add(path);
            }
          }
          if (pathsToDelete.isNotEmpty) {
            await _supabase.storage.from('lost_found_images').remove(pathsToDelete);
          }
        }
      }

      // Delete from DB
      await _supabase.from('lost_found_items').delete().eq('id', itemId);
      
      // Update UI
      await fetchMyItems();
      await fetchItems();
      
      return true;
    } catch (e) {
      debugPrint("Delete error: $e");
      return false;
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}