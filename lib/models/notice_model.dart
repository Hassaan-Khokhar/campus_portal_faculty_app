
enum NoticeType { scholarship, holiday, academic, alert, general }

class Notice {
  final String title;
  final String description;
  final DateTime datePosted;
  final DateTime? deadline;
  final NoticeType type;
  final bool isFacultyOnly;

  Notice({
    required this.title,
    required this.description,
    required this.datePosted,
    this.deadline,
    required this.type,
    required this.isFacultyOnly,
  });

  // Factory to convert DB JSON to Notice Object
  factory Notice.fromJson(Map<String, dynamic> json) {
    return Notice(
      title: json['title'] ?? 'No Title',
      description: json['description'] ?? '',
      datePosted: DateTime.parse(json['date_posted']), // Supabase returns ISO string
      deadline: json['deadline'] != null ? DateTime.parse(json['deadline']) : null,
      isFacultyOnly: json['is_faculty_only'] ?? false,
      type: _mapStringToType(json['type']),
    );
  }

  static NoticeType _mapStringToType(String? typeString) {
    switch (typeString?.toLowerCase()) {
      case 'scholarship': return NoticeType.scholarship;
      case 'holiday': return NoticeType.holiday;
      case 'academic': return NoticeType.academic;
      case 'alert': return NoticeType.alert;
      default: return NoticeType.general;
    }
  }
}

