import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../faculty_notice_board.dart';
import '../general_notices_page.dart';

class NotificationService {
  final _supabase = Supabase.instance.client;
  RealtimeChannel? _channel;

  // Listen for new notices
  void listenForNotices(BuildContext context, {required bool isFaculty}) {
    // Prevent duplicate subscriptions
    if (_channel != null) return;

    _channel = _supabase
        .channel('public:notices')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notices',
          callback: (payload) {
            final newNotice = payload.newRecord;
            
            // Safe boolean check (handles nulls)
            bool isFacultyOnly = newNotice['is_faculty_only'] ?? false;
            String title = newNotice['title'] ?? 'New Notice';

            // --- FILTER LOGIC ---
            // 1. If I am a Student (isFaculty = false) AND it's a Faculty notice -> IGNORE
            if (!isFaculty && isFacultyOnly) {
              return; 
            }

            // 2. If I am Faculty (isFaculty = true), I see EVERYTHING.
            //    (General notices pass through, Faculty notices pass through)

            // --- SHOW NOTIFICATION ---
            if (context.mounted) {
              _showLiveNotification(context, title, isFacultyOnly);
            }
          },
        )
        .subscribe();
  }

  void stopListening() {
    if (_channel != null) {
      _supabase.removeChannel(_channel!);
      _channel = null;
    }
  }

  // --- VISUAL LOGIC ---
  void _showLiveNotification(BuildContext context, String title, bool isFacultyOnly) {
    // Define styles based on type
    final Color bgColor = isFacultyOnly ? const Color(0xFF5E35B1) : Colors.blue.shade700; // Purple vs Blue
    final IconData icon = isFacultyOnly ? Icons.security : Icons.campaign;
    final String label = isFacultyOnly ? "STAFF ALERT" : "NEW ANNOUNCEMENT";

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        elevation: 6,
        behavior: SnackBarBehavior.floating,
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 5),
        content: Row(
          children: [
            // Icon Box
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            
            // Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Label Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 10, 
                        fontWeight: FontWeight.bold, 
                        color: Colors.white70,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Title
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold, 
                      fontSize: 15, 
                      color: Colors.white
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: "VIEW",
          textColor: Colors.white,
          backgroundColor: Colors.white.withOpacity(0.2),
          onPressed: () {
            if (isFacultyOnly) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const FacultyNoticesPage()),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const GeneralNoticesPage()),
              );
            }
          },
        ),
      ),
    );
  }
}