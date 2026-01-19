import 'package:flutter/foundation.dart'; // For kIsWeb
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // For TextInputFormatter
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'dart:typed_data';
import 'providers/faculty_auth_provider.dart'; 

class FacultyRegisterPage extends StatefulWidget {
  const FacultyRegisterPage({super.key});

  @override
  State<FacultyRegisterPage> createState() => _FacultyRegisterPageState();
}

class _FacultyRegisterPageState extends State<FacultyRegisterPage> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPassController = TextEditingController();

  // Theme: Faculty Teal
  final Color _themeColor = const Color(0xFF00897B);

  final List<String> _departments = [
    'Computer Science',
    'Civil Engineering',
    'Mechanical Engineering',
    'Electrical & Computer Engineering',
    'Management Sciences',
    'Humanities',
  ];
  String? _selectedDepartment;

  bool _isPasswordObscured = true;
  bool _isConfirmObscured = true;
  
  // Image State
  bool _isIdCardSelected = false;
  String? _selectedFileName;
  Uint8List? _webImageBytes;

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  // --- IMAGE PICKER LOGIC (Adapted from Student App) ---
  
  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(source: source, imageQuality: 70);
      if (image != null) {
        final Uint8List bytes = await image.readAsBytes();
        setState(() {
          _webImageBytes = bytes;
          _selectedFileName = image.name;
          _isIdCardSelected = true;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to pick image. Check permissions.')));
    }
  }

  void _handleImageSelection() {
    final double screenWidth = MediaQuery.of(context).size.width;
    // Desktop/Web -> Direct Gallery. Mobile -> Show Option Sheet.
    if (kIsWeb || screenWidth > 800) {
      _pickImage(ImageSource.gallery);
    } else {
      _showImageSourceOptions();
    }
  }

  void _showImageSourceOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<FacultyAuthProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87), onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Faculty Registration", style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 8),
                  Text("Join the academic portal", style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.grey[600])),
                  const SizedBox(height: 30),

                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _buildTextField(controller: _nameController, label: "Full Name", icon: Icons.person_outline),
                        const SizedBox(height: 16),

                        // --- FACULTY ID (With Smart Formatter) ---
                        TextFormField(
                          controller: _idController,
                          inputFormatters: [FacultyIdFormatter()],
                          decoration: InputDecoration(
                            labelText: "Faculty ID",
                            hintText: 'CUI-HUM-001',
                            prefixIcon: Icon(Icons.badge_outlined, color: Colors.grey[600]),
                            filled: true,
                            fillColor: Colors.grey[50],
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _themeColor, width: 2)),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) return "Please enter Faculty ID";
                            // Regex check for CUI-XXX-000
                            if (!RegExp(r'^CUI-[A-Z]{3}-\d{3}$').hasMatch(value)) {
                              return "Invalid Format (e.g. CUI-HUM-001)";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        DropdownButtonFormField<String>(
                          value: _selectedDepartment,
                          decoration: InputDecoration(
                            labelText: "Department",
                            prefixIcon: Icon(Icons.domain_outlined, color: Colors.grey[600]),
                            filled: true,
                            fillColor: Colors.grey[50],
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _themeColor, width: 2)),
                          ),
                          isExpanded: true,
                          items: _departments.map((dept) => DropdownMenuItem(value: dept, child: Text(dept, overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (value) => setState(() => _selectedDepartment = value),
                          validator: (value) => value == null ? 'Select Department' : null,
                        ),
                        const SizedBox(height: 16),

                        _buildTextField(controller: _emailController, label: "Email Address", icon: Icons.email_outlined, inputType: TextInputType.emailAddress),
                        const SizedBox(height: 16),

                        _buildTextField(
                          controller: _passwordController, 
                          label: "Password", 
                          icon: Icons.lock_outline, 
                          isPassword: true, 
                          isObscured: _isPasswordObscured,
                          onVisibilityToggle: () => setState(() => _isPasswordObscured = !_isPasswordObscured)
                        ),
                        const SizedBox(height: 16),

                        _buildTextField(
                          controller: _confirmPassController, 
                          label: "Confirm Password", 
                          icon: Icons.lock_outline, 
                          isPassword: true, 
                          isObscured: _isConfirmObscured,
                          onVisibilityToggle: () => setState(() => _isConfirmObscured = !_isConfirmObscured),
                          validator: (val) => val != _passwordController.text ? "Passwords do not match" : null
                        ),
                        const SizedBox(height: 24),

                        const Align(alignment: Alignment.centerLeft, child: Text("Upload Faculty ID Card", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
                        const SizedBox(height: 10),
                        
                        // --- IMAGE UPLOAD WIDGET (Using _handleImageSelection) ---
                        GestureDetector(
                          onTap: _handleImageSelection, // Calls the smart picker logic
                          child: Container(
                            height: 120, width: double.infinity,
                            decoration: BoxDecoration(
                              color: _isIdCardSelected ? _themeColor.withOpacity(0.1) : Colors.grey[100],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _isIdCardSelected ? _themeColor : Colors.grey.shade300, width: 1.5),
                            ),
                            child: _webImageBytes != null 
                              ? ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(_webImageBytes!, fit: BoxFit.cover))
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(_isIdCardSelected ? Icons.check_circle : Icons.cloud_upload_outlined, size: 40, color: _isIdCardSelected ? _themeColor : Colors.grey),
                                    const SizedBox(height: 8),
                                    Text(_isIdCardSelected ? "ID Card Selected" : "Tap to upload image", style: TextStyle(color: _isIdCardSelected ? _themeColor : Colors.grey[600], fontWeight: _isIdCardSelected ? FontWeight.bold : FontWeight.normal)),
                                  ],
                                ),
                          ),
                        ),

                        const SizedBox(height: 30),

                        // --- REGISTER BUTTON ---
                        SizedBox(
                          width: double.infinity, height: 55,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: _themeColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                            onPressed: authProvider.isLoading ? null : () async {
                              if (_formKey.currentState!.validate()) {
                                if (!_isIdCardSelected) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please upload your ID card'), backgroundColor: Colors.red));
                                  return;
                                }
                                
                                final error = await authProvider.registerFaculty(
                                  name: _nameController.text.trim(),
                                  facultyId: _idController.text.trim(),
                                  department: _selectedDepartment!,
                                  email: _emailController.text.trim(),
                                  password: _passwordController.text.trim(),
                                  imageBytes: _webImageBytes,
                                );

                                if (!mounted) return;

                                if (error == null) {
                                  showDialog(
                                    context: context, barrierDismissible: false,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text("Registration Successful"),
                                      content: const Text("Your account has been created. Please check your email for verification before logging in."),
                                      actions: [TextButton(onPressed: () { Navigator.pop(ctx); Navigator.pop(context); }, child: const Text("OK"))],
                                    ),
                                  );
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red, duration: const Duration(seconds: 4)));
                                }
                              }
                            },
                            child: authProvider.isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("REGISTER FACULTY", style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Already have an account? ", style: TextStyle(color: Colors.grey[700])),
                      GestureDetector(onTap: () => Navigator.pop(context), child: Text("Login", style: TextStyle(color: _themeColor, fontWeight: FontWeight.bold, fontSize: 15))),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    required IconData icon,
    bool isPassword = false,
    bool isObscured = false,
    VoidCallback? onVisibilityToggle,
    TextInputType inputType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isObscured,
      keyboardType: inputType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: Colors.grey[600]), 
        suffixIcon: isPassword ? IconButton(icon: Icon(isObscured ? Icons.visibility_off : Icons.visibility, color: Colors.grey), onPressed: onVisibilityToggle) : null,
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _themeColor, width: 2)),
      ),
      validator: validator ?? (value) => (value == null || value.isEmpty) ? 'Please enter your $label' : null,
    );
  }
}

// --- SMART FORMATTER ---
class FacultyIdFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    String text = newValue.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (text.length > 9) text = text.substring(0, 9);

    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      if (i == 3) buffer.write('-');
      if (i == 6) buffer.write('-');
      buffer.write(text[i]);
    }

    final String formatted = buffer.toString();
    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}