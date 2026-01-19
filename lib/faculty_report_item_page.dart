import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'dart:typed_data';
import '../providers/faculty_lost_found_provider.dart';

class FacultyReportItemPage extends StatefulWidget {
  const FacultyReportItemPage({super.key});

  @override
  State<FacultyReportItemPage> createState() => _FacultyReportItemPageState();
}

class _FacultyReportItemPageState extends State<FacultyReportItemPage> {
  final _formKey = GlobalKey<FormState>();
  final Color _facultyColor = const Color(0xFF00897B);

  bool _isLost = true;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  final List<Uint8List> _imageBytesList = [];

  // --- Image Picker Logic ---
  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(source: source, imageQuality: 50);
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() => _imageBytesList.add(bytes));
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  void _handleImageSelection() {
    final double screenWidth = MediaQuery.of(context).size.width;
    if (kIsWeb || screenWidth > 800) {
      _pickImage(ImageSource.gallery);
    } else {
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) => SafeArea(
          child: Wrap(children: [
            ListTile(leading: const Icon(Icons.photo_camera), title: const Text('Take Photo'), onTap: () { Navigator.pop(ctx); _pickImage(ImageSource.camera); }),
            ListTile(leading: const Icon(Icons.photo_library), title: const Text('Choose from Gallery'), onTap: () { Navigator.pop(ctx); _pickImage(ImageSource.gallery); }),
          ]),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FacultyLostFoundProvider>(context);
    final Color activeColor = _isLost ? Colors.redAccent : _facultyColor;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text("Report Item", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87), onPressed: () => Navigator.pop(context)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Type Toggle
                  Row(children: [
                    Expanded(child: _buildTypeButton("I Lost an Item", true, activeColor)),
                    const SizedBox(width: 10),
                    Expanded(child: _buildTypeButton("I Found an Item", false, activeColor)),
                  ]),
                  const SizedBox(height: 24),

                  _buildTextField(_titleController, "Item Name", Icons.shopping_bag_outlined),
                  const SizedBox(height: 16),
                  _buildTextField(_descriptionController, "Description", Icons.description_outlined, maxLines: 3),
                  const SizedBox(height: 16),
                  _buildTextField(_locationController, _isLost ? "Lost Location" : "Found Location", Icons.location_on_outlined),
                  const SizedBox(height: 16),

                  Row(children: [
                    Expanded(child: _buildDatePicker(context)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildTimePicker(context)),
                  ]),
                  const SizedBox(height: 24),

                  const Text("Contact Information", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  _buildTextField(_nameController, "Contact Name", Icons.person_outline),
                  const SizedBox(height: 16),
                  _buildTextField(_phoneController, "Phone Number", Icons.phone_outlined, inputType: TextInputType.phone),
                  const SizedBox(height: 24),

                  const Text("Photos", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  _buildPhotoList(activeColor),
                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: activeColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: provider.isLoading ? null : () => _submitForm(provider),
                      child: provider.isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("SUBMIT REPORT", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submitForm(FacultyLostFoundProvider provider) async {
    if (_formKey.currentState!.validate()) {
      if (_selectedDate == null || _selectedTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select Date and Time')));
        return;
      }

      final DateTime fullDate = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, _selectedTime!.hour, _selectedTime!.minute);

      final error = await provider.reportItem(
        title: _titleController.text,
        description: _descriptionController.text,
        location: _locationController.text,
        contactName: _nameController.text,
        contactPhone: _phoneController.text,
        isLost: _isLost,
        date: fullDate,
        images: _imageBytesList,
      );

      if (!mounted) return;

      if (error == null) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Report Submitted"),
            content: const Text("Your item has been submitted for admin approval."),
            actions: [TextButton(onPressed: () { Navigator.pop(ctx); Navigator.pop(context); }, child: const Text("OK"))],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $error"), backgroundColor: Colors.red));
      }
    }
  }

  // --- Helper Widgets ---
  Widget _buildTypeButton(String label, bool isLostButton, Color activeColor) {
    bool isSelected = _isLost == isLostButton;
    return GestureDetector(
      onTap: () => setState(() => _isLost = isLostButton),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.grey[200],
          borderRadius: BorderRadius.circular(10),
          border: isSelected ? Border.all(color: activeColor, width: 2) : null,
        ),
        child: Center(
          child: Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? activeColor : Colors.grey[600])),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController c, String l, IconData i, {TextInputType inputType = TextInputType.text, int maxLines = 1}) {
    return TextFormField(controller: c, keyboardType: inputType, maxLines: maxLines, decoration: InputDecoration(labelText: l, prefixIcon: Icon(i), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)), validator: (v) => v!.isEmpty ? "Required" : null);
  }

  Widget _buildDatePicker(BuildContext context) {
    return InkWell(
      onTap: () async {
        final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2024), lastDate: DateTime.now());
        if (d != null) setState(() => _selectedDate = d);
      },
      child: _buildPickerContainer(Icons.calendar_today, _selectedDate == null ? "Date" : "${_selectedDate!.day}/${_selectedDate!.month}"),
    );
  }

  Widget _buildTimePicker(BuildContext context) {
    return InkWell(
      onTap: () async {
        final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
        if (t != null) setState(() => _selectedTime = t);
      },
      child: _buildPickerContainer(Icons.access_time, _selectedTime == null ? "Time" : _selectedTime!.format(context)),
    );
  }

  Widget _buildPickerContainer(IconData icon, String text) {
    return Container(padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Row(children: [Icon(icon, size: 20), const SizedBox(width: 10), Text(text)]));
  }

  Widget _buildPhotoList(Color activeColor) {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _imageBytesList.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return GestureDetector(
              onTap: _handleImageSelection,
              child: Container(width: 100, decoration: BoxDecoration(color: activeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: activeColor.withOpacity(0.5))), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo, color: activeColor), const Text("Add Photo", style: TextStyle(fontSize: 12))])),
            );
          }
          return Container(width: 100, decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), image: DecorationImage(image: MemoryImage(_imageBytesList[index - 1]), fit: BoxFit.cover)), child: Stack(children: [Positioned(right: 4, top: 4, child: GestureDetector(onTap: () => setState(() => _imageBytesList.removeAt(index - 1)), child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.close, size: 14, color: Colors.white))))]));
        },
      ),
    );
  }
}