import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'manage_schedule_page.dart';
import 'models/slot_model.dart';
import 'providers/faculty_timetable_provider.dart';

class FacultyTimetablePage extends StatefulWidget {
  const FacultyTimetablePage({super.key});

  @override
  State<FacultyTimetablePage> createState() => _FacultyTimetablePageState();
}

class _FacultyTimetablePageState extends State<FacultyTimetablePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Faculty Theme: Teal
  final Color _facultyColor = const Color(0xFF00897B);

  final List<String> _days = ["Mon", "Tue", "Wed", "Thu", "Fri"];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _days.length, vsync: this);

    // Auto-select today's tab
    final todayIndex = _getTodayIndex();
    if (todayIndex >= 0) _tabController.index = todayIndex;

    // Load timetable from Supabase
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<FacultyTimetableProvider>(context, listen: false).loadSchedule();
    });
  }

  int _getTodayIndex() {
    final weekday = DateTime.now().weekday; // 1=Mon, 5=Fri
    if (weekday >= 1 && weekday <= 5) return weekday - 1;
    return 0; // Default to Mon on weekends
  }

  String _getTodayAbbr() {
    const abbrs = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    final wd = DateTime.now().weekday;
    if (wd >= 1 && wd <= 5) return abbrs[wd - 1];
    return '';
  }

  /// Parse "08:30 AM" format to a comparable DateTime (today's date)
  DateTime? _parseTime(String timeStr) {
    try {
      timeStr = timeStr.trim().toUpperCase();
      final parts = timeStr.split(' '); // ["08:30", "AM"]
      if (parts.length != 2) return null;
      final timeParts = parts[0].split(':'); // ["08", "30"]
      int hour = int.parse(timeParts[0]);
      int minute = int.parse(timeParts[1]);
      final isPM = parts[1] == 'PM';
      if (isPM && hour != 12) hour += 12;
      if (!isPM && hour == 12) hour = 0;
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, hour, minute);
    } catch (_) {
      return null;
    }
  }

  bool _isCurrentSlot(String day, SlotData slot) {
    if (day != _getTodayAbbr()) return false;
    final start = _parseTime(slot.startTime);
    final end = _parseTime(slot.endTime);
    if (start == null || end == null) return false;
    final now = DateTime.now();
    return now.isAfter(start) && now.isBefore(end);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FacultyTimetableProvider>(context);
    final weeklySchedule = provider.weeklySchedule;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "My Timetable",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            height: 45,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(25),
            ),
            child: TabBar(
              controller: _tabController,
              // FIX: Forces the indicator to fill the entire tab width
              indicatorSize: TabBarIndicatorSize.tab, 
              indicator: BoxDecoration(
                color: _facultyColor,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: _facultyColor.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.grey[600],
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              dividerColor: Colors.transparent,
              tabs: _days.map((day) => Tab(text: day)).toList(),
            ),
          ),
        ),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00897B)))
          : TabBarView(
              controller: _tabController,
              children: _days.map((day) => _buildDayView(day, weeklySchedule)).toList(),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final updatedSchedule = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ManageSchedulePage(initialSchedule: weeklySchedule),
            ),
          );

          // updatedSchedule is returned only when saved successfully from ManageSchedulePage
          if (updatedSchedule != null) {
            // Refresh from provider (already updated by ManageSchedulePage)
            Provider.of<FacultyTimetableProvider>(context, listen: false).loadSchedule();
          }
        },
        backgroundColor: _facultyColor,
        icon: const Icon(Icons.edit_calendar, color: Colors.white),
        label: const Text("Manage Schedule", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildDayView(String day, Map<String, List<SlotData>> weeklySchedule) {
    List<SlotData> slots = weeklySchedule[day] ?? [];

    if (slots.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: slots.length,
      itemBuilder: (context, index) {
        final isCurrent = _isCurrentSlot(day, slots[index]);
        return _buildTimelineCard(slots[index], isLast: index == slots.length - 1, isCurrent: isCurrent);
      },
    );
  }

  Widget _buildTimelineCard(SlotData slot, {required bool isLast, bool isCurrent = false}) {
    Color accentColor;
    IconData icon;

    switch (slot.type) {
      case SlotType.classSession:
        accentColor = _facultyColor;
        icon = Icons.class_outlined;
        break;
      case SlotType.breakTime:
        return _buildBreakDivider(slot);
      case SlotType.officeHour:
      default:
        accentColor = Colors.green;
        icon = Icons.meeting_room_outlined;
        break;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time Column
          SizedBox(
            width: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  slot.startTime,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: isCurrent ? _facultyColor : Colors.black87,
                  ),
                ),
                Text(
                  slot.endTime,
                  style: TextStyle(color: isCurrent ? _facultyColor.withOpacity(0.6) : Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          
          // Timeline Line
          Column(
            children: [
              Container(
                width: isCurrent ? 16 : 12,
                height: isCurrent ? 16 : 12,
                decoration: BoxDecoration(
                  color: isCurrent ? _facultyColor : accentColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: (isCurrent ? _facultyColor : accentColor).withOpacity(isCurrent ? 0.6 : 0.3),
                      blurRadius: isCurrent ? 8 : 4,
                      spreadRadius: isCurrent ? 2 : 0,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: isLast 
                    ? Container() 
                    : Container(width: 2, color: Colors.grey[200]),
              ),
            ],
          ),
          const SizedBox(width: 12),

          // Content Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20.0),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isCurrent ? _facultyColor.withOpacity(0.06) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: isCurrent ? _facultyColor.withOpacity(0.15) : Colors.grey.withOpacity(0.05),
                      blurRadius: isCurrent ? 12 : 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: isCurrent
                      ? Border.all(color: _facultyColor.withOpacity(0.4), width: 1.5)
                      : Border(left: BorderSide(color: accentColor, width: 4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            slot.type == SlotType.officeHour ? "Office Hour" : slot.title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isCurrent)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _facultyColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text("NOW", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                          )
                        else
                          Icon(icon, size: 20, color: accentColor.withOpacity(0.5)),
                      ],
                    ),
                    if (slot.type == SlotType.classSession) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              slot.batch,
                              style: const TextStyle(fontSize: 11, color: Colors.blue, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.location_on_outlined, size: 14, color: Colors.grey[500]),
                          const SizedBox(width: 4),
                          Text(
                            slot.room,
                            style: TextStyle(color: Colors.grey[600], fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                    if (slot.type == SlotType.officeHour)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          "Available for consultation",
                          style: TextStyle(color: Colors.green[700], fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakDivider(SlotData slot) {
    return Padding(
      padding: const EdgeInsets.only(left: 92, bottom: 20),
      child: Row(
        children: [
          const Icon(Icons.coffee, size: 18, color: Colors.grey),
          const SizedBox(width: 8),
          Text(
            "Break (${slot.startTime} - ${slot.endTime})",
            style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic),
          ),
          const Expanded(child: Divider(indent: 10)),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.calendar_today_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            "No classes scheduled for this day.",
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            "Tap 'Manage Schedule' to add slots.",
            style: TextStyle(color: _facultyColor, fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}