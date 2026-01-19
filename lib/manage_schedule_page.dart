import 'package:flutter/material.dart';

// --- Shared Models ---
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
}

class ManageSchedulePage extends StatefulWidget {
  final Map<String, List<SlotData>> initialSchedule;
  const ManageSchedulePage({super.key, required this.initialSchedule});

  @override
  State<ManageSchedulePage> createState() => _ManageSchedulePageState();
}

class _ManageSchedulePageState extends State<ManageSchedulePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Map<String, List<SlotData>> _schedule;

  final Color _facultyColor = const Color(0xFF00897B);
  final List<String> _days = ["Mon", "Tue", "Wed", "Thu", "Fri"];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _days.length, vsync: this);
    _schedule = Map.from(widget.initialSchedule); 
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
          "Edit Timetable",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, _schedule); // Return updated data
            },
            child: Text("SAVE", style: TextStyle(color: _facultyColor, fontWeight: FontWeight.bold)),
          )
        ],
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
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.grey[600],
              dividerColor: Colors.transparent,
              tabs: _days.map((day) => Tab(text: day)).toList(),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _days.map((day) => _buildDayEditor(day)).toList(),
      ),
    );
  }

  Widget _buildDayEditor(String day) {
    List<SlotData> slots = _schedule[day] ?? [];

    return Column(
      children: [
        Expanded(
          child: slots.isEmpty
              ? Center(
                  child: Text(
                    "No slots added for $day",
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: slots.length,
                  itemBuilder: (context, index) {
                    return _buildSlotEditorCard(day, index, slots[index]);
                  },
                ),
        ),
        // Bottom Bar to Add Slots
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -4)),
            ],
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  if (_schedule[day] == null) _schedule[day] = [];
                  _schedule[day]!.add(SlotData.empty());
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _facultyColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("Add New Slot", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlotEditorCard(String day, int index, SlotData slot) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Delete & Time
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Slot ${index + 1}", style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                  onPressed: () {
                    setState(() {
                      _schedule[day]!.removeAt(index);
                    });
                  },
                ),
              ],
            ),
            
            // Time Pickers Row
            Row(
              children: [
                Expanded(
                  child: _buildTimePickerField("Start", slot.startTime, (val) => setState(() => slot.startTime = val)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildTimePickerField("End", slot.endTime, (val) => setState(() => slot.endTime = val)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Type Selector
            DropdownButtonFormField<SlotType>(
              value: slot.type,
              decoration: InputDecoration(
                labelText: "Activity Type",
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              items: const [
                DropdownMenuItem(value: SlotType.classSession, child: Text("Class / Lecture")),
                DropdownMenuItem(value: SlotType.officeHour, child: Text("Office Hour (Free)")),
                DropdownMenuItem(value: SlotType.breakTime, child: Text("Break")),
              ],
              onChanged: (val) {
                setState(() {
                  slot.type = val!;
                });
              },
            ),
            
            // Conditional Fields
            if (slot.type == SlotType.classSession) ...[
              const SizedBox(height: 16),
              TextFormField(
                initialValue: slot.title,
                decoration: const InputDecoration(labelText: "Course Name", border: OutlineInputBorder()),
                onChanged: (val) => slot.title = val,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: slot.batch,
                      decoration: const InputDecoration(labelText: "Class (e.g. BCS-5B)", border: OutlineInputBorder()),
                      onChanged: (val) => slot.batch = val,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      initialValue: slot.room,
                      decoration: const InputDecoration(labelText: "Room/Lab", border: OutlineInputBorder()),
                      onChanged: (val) => slot.room = val,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTimePickerField(String label, String value, Function(String) onChanged) {
    return InkWell(
      onTap: () async {
        TimeOfDay initial = _parseTime(value);
        final TimeOfDay? picked = await showTimePicker(
          context: context,
          initialTime: initial,
        );
        if (picked != null) {
          onChanged(picked.format(context));
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            const Icon(Icons.access_time, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  TimeOfDay _parseTime(String s) {
    // Basic parser for "HH:MM AM/PM" to TimeOfDay
    try {
      final format = RegExp(r"(\d+):(\d+)\s*(AM|PM)");
      final match = format.firstMatch(s);
      if (match != null) {
        int hour = int.parse(match.group(1)!);
        int minute = int.parse(match.group(2)!);
        String period = match.group(3)!;
        if (period == "PM" && hour != 12) hour += 12;
        if (period == "AM" && hour == 12) hour = 0;
        return TimeOfDay(hour: hour, minute: minute);
      }
    } catch (e) {
      // fallback
    }
    return TimeOfDay.now();
  }
}