import 'package:flutter/material.dart';
import 'manage_schedule_page.dart';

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

  // Mock Data
  Map<String, List<SlotData>> _weeklySchedule = {
    "Mon": [], // Empty day
    "Tue": [],
    "Wed": [
      SlotData(
        startTime: "08:30 AM",
        endTime: "10:00 AM",
        title: "Intro to Computing",
        room: "Lab 1",
        batch: "BCS-1A",
        type: SlotType.classSession,
      ),
      SlotData(
        startTime: "10:00 AM",
        endTime: "11:30 AM",
        title: "",
        room: "Faculty Office",
        batch: "",
        type: SlotType.officeHour,
      ),
    ],
    "Thu": [],
    "Fri": [],
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _days.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
      body: TabBarView(
        controller: _tabController,
        children: _days.map((day) => _buildDayView(day)).toList(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final updatedSchedule = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ManageSchedulePage(initialSchedule: _weeklySchedule),
            ),
          );

          if (updatedSchedule != null) {
            setState(() {
              _weeklySchedule = updatedSchedule;
            });
          }
        },
        backgroundColor: _facultyColor,
        icon: const Icon(Icons.edit_calendar, color: Colors.white),
        label: const Text("Manage Schedule", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildDayView(String day) {
    List<SlotData> slots = _weeklySchedule[day] ?? [];

    if (slots.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: slots.length,
      itemBuilder: (context, index) {
        return _buildTimelineCard(slots[index], isLast: index == slots.length - 1);
      },
    );
  }

  Widget _buildTimelineCard(SlotData slot, {required bool isLast}) {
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
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  slot.endTime,
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          
          // Timeline Line
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: accentColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [BoxShadow(color: accentColor.withOpacity(0.3), blurRadius: 4)],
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4)),
                  ],
                  border: Border(left: BorderSide(color: accentColor, width: 4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // FIX: Use Expanded to prevent overflow if title is long
                        Expanded(
                          child: Text(
                            slot.type == SlotType.officeHour ? "Office Hour" : slot.title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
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