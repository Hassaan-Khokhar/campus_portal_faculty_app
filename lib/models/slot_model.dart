
// --- Shared Timetable Models ---
enum SlotType { classSession, breakTime, officeHour, busy, free }

class SlotData {
  String startTime;
  String endTime;
  String title;
  String room;
  String batch;
  SlotType type;

  SlotData({
    required this.startTime,
    required this.endTime,
    required this.title,
    required this.room,
    required this.batch,
    required this.type,
  });

  factory SlotData.empty() {
    return SlotData(
      startTime: "09:00 AM",
      endTime: "10:30 AM",
      title: "",
      room: "",
      batch: "",
      type: SlotType.officeHour,
    );
  }

  // --- Supabase Serialization ---

  /// Convert SlotData to a JSON map for Supabase insert
  Map<String, dynamic> toJson({required String facultyAuthId, required String day, required int slotOrder}) {
    return {
      'faculty_auth_id': facultyAuthId,
      'day': day,
      'slot_order': slotOrder,
      'start_time': startTime,
      'end_time': endTime,
      'slot_type': _slotTypeToString(type),
      'title': title,
      'room': room,
      'batch': batch,
    };
  }

  /// Create SlotData from a Supabase JSON row
  factory SlotData.fromJson(Map<String, dynamic> json) {
    return SlotData(
      startTime: json['start_time'] ?? '09:00 AM',
      endTime: json['end_time'] ?? '10:30 AM',
      title: json['title'] ?? '',
      room: json['room'] ?? '',
      batch: json['batch'] ?? '',
      type: _stringToSlotType(json['slot_type']),
    );
  }

  // --- Helpers ---
  static String _slotTypeToString(SlotType type) {
    switch (type) {
      case SlotType.classSession: return 'classSession';
      case SlotType.breakTime: return 'breakTime';
      case SlotType.officeHour: return 'officeHour';
      case SlotType.busy: return 'busy';
      case SlotType.free: return 'free';
    }
  }

  static SlotType _stringToSlotType(String? typeString) {
    switch (typeString) {
      case 'classSession': return SlotType.classSession;
      case 'breakTime': return SlotType.breakTime;
      case 'officeHour': return SlotType.officeHour;
      case 'busy': return SlotType.busy;
      case 'free': return SlotType.free;
      default: return SlotType.officeHour;
    }
  }
}
