import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/slot_model.dart';
import 'providers/faculty_timetable_provider.dart';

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

  // Max slots per day
  static const int _maxSlotsPerDay = 8;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _days.length, vsync: this);
    // Deep copy the initial schedule so we don't mutate the original
    _schedule = {};
    for (final day in widget.initialSchedule.keys) {
      _schedule[day] = List.from(widget.initialSchedule[day] ?? []);
    }
    // Ensure all days exist
    for (final day in _days) {
      _schedule.putIfAbsent(day, () => []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FacultyTimetableProvider>(context);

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
          provider.isSaving
              ? const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF00897B)),
                  ),
                )
              : TextButton(
                  onPressed: () => _handleSave(provider),
                  child: Text("SAVE", style: TextStyle(color: _facultyColor, fontWeight: FontWeight.bold)),
                ),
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

  // --- SAVE HANDLER ---
  Future<void> _handleSave(FacultyTimetableProvider provider) async {
    // Validate and Auto-sort slots by start time before saving
    for (final day in _schedule.keys) {
      final slots = _schedule[day] ?? [];
      
      // 1. Sort
      slots.sort((a, b) {
        final tA = _parseTime(a.startTime);
        final tB = _parseTime(b.startTime);
        final minA = tA.hour * 60 + tA.minute;
        final minB = tB.hour * 60 + tB.minute;
        return minA.compareTo(minB);
      });

      // 2. Validate
      for (int i = 0; i < slots.length; i++) {
        final current = slots[i];
        final startT = _parseTime(current.startTime);
        final endT = _parseTime(current.endTime);
        final startMin = startT.hour * 60 + startT.minute;
        final endMin = endT.hour * 60 + endT.minute;

        if (startMin >= endMin) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error on $day: End time must be after start time."), backgroundColor: Colors.red),
          );
          return;
        }

        if (i < slots.length - 1) {
          final next = slots[i + 1];
          final nextStartT = _parseTime(next.startTime);
          final nextStartMin = nextStartT.hour * 60 + nextStartT.minute;

          if (endMin > nextStartMin) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Error on $day: Slots cannot overlap."), backgroundColor: Colors.red),
            );
            return;
          }
        }
      }
    }

    final error = await provider.saveSchedule(_schedule);

    if (!mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Timetable saved successfully!"),
          backgroundColor: _facultyColor,
        ),
      );
      Navigator.pop(context, _schedule); // Return data to trigger refresh
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    }
  }

  SlotData _createDefaultSlot(BuildContext context) {
    final now = TimeOfDay.now();
    int endHour = now.hour + 1;
    int endMinute = now.minute + 30;
    if (endMinute >= 60) {
      endMinute -= 60;
      endHour += 1;
    }
    if (endHour >= 24) {
      endHour -= 24;
    }
    final end = TimeOfDay(hour: endHour, minute: endMinute);

    return SlotData(
      startTime: now.format(context),
      endTime: end.format(context),
      title: "",
      room: "",
      batch: "",
      type: SlotType.officeHour,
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
              onPressed: slots.length >= _maxSlotsPerDay
                  ? null // Disable button when max reached
                  : () {
                      setState(() {
                        if (_schedule[day] == null) _schedule[day] = [];
                        _schedule[day]!.add(_createDefaultSlot(context));
                      });
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: _facultyColor,
                disabledBackgroundColor: Colors.grey[300],
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: Icon(
                slots.length >= _maxSlotsPerDay ? Icons.block : Icons.add,
                color: Colors.white,
              ),
              label: Text(
                slots.length >= _maxSlotsPerDay
                    ? "Max $_maxSlotsPerDay Slots Reached"
                    : "Add New Slot (${slots.length}/$_maxSlotsPerDay)",
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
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
                  child: _buildTimePickerField("Start", slot.startTime, (val) {
                    setState(() {
                      slot.startTime = val;
                      // Auto-update end time to 1.5h later
                      final start = _parseTime(val);
                      int endHour = start.hour + 1;
                      int endMinute = start.minute + 30;
                      if (endMinute >= 60) {
                        endMinute -= 60;
                        endHour += 1;
                      }
                      if (endHour >= 24) endHour -= 24;
                      final end = TimeOfDay(hour: endHour, minute: endMinute);
                      slot.endTime = end.format(context);
                    });
                  }),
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