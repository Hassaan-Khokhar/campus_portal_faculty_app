import 'package:campus_portal_faculty/faculty_dashboard.dart';
import 'package:campus_portal_faculty/forgot_password_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Required for Formatter
import 'package:provider/provider.dart'; // Required for Provider
import 'faculty_register_page.dart';
import 'providers/faculty_auth_provider.dart'; // Import your provider

class FacultyLoginPage extends StatefulWidget {
  const FacultyLoginPage({super.key});

  @override
  State<FacultyLoginPage> createState() => _FacultyLoginPageState();
}

class _FacultyLoginPageState extends State<FacultyLoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  bool _isObscured = true;

  // Hardcoded Faculty Theme
  final Color _themeColor = const Color(0xFF00897B);

  @override
  void dispose() {
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Access Provider
    final authProvider = Provider.of<FacultyAuthProvider>(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 1. Logo
                  Container(
                    height: 120, width: 120,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: _themeColor.withOpacity(0.1)),
                    child: ClipOval(
                      child: Padding(
                        padding: const EdgeInsets.all(15.0),
                        child: Image.asset(
                          "assets/images/cp_faculty.png",
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(Icons.school_rounded, size: 50, color: _themeColor);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  
                  // 2. Header
                  Text("Faculty Portal", style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 8),
                  Text("Academic Staff Authorization", style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.grey[600])),
                  const SizedBox(height: 40),

                  // 3. Form
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        // Faculty ID
                        TextFormField(
                          controller: _idController,
                          // Use the same formatter as Registration for consistency
                          inputFormatters: [FacultyIdFormatter()], 
                          decoration: InputDecoration(
                            labelText: 'Faculty ID',
                            hintText: 'e.g. CUI-FAC-2023',
                            prefixIcon: Icon(Icons.badge_outlined, color: _themeColor),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Required';
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Password
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _isObscured,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: Icon(Icons.lock_outline, color: _themeColor),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            suffixIcon: IconButton(
                              icon: Icon(_isObscured ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                              onPressed: () => setState(() => _isObscured = !_isObscured),
                            ),
                          ),
                          validator: (value) => (value == null || value.isEmpty) ? 'Enter Password' : null,
                        ),
                        const SizedBox(height: 10),

                        // Forgot Password
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FacultyForgotPasswordPage())),
                            child: Text("Forgot Password?", style: TextStyle(color: _themeColor, fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Login Button
                        SizedBox(
                          width: double.infinity, height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _themeColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 2,
                            ),
                            onPressed: authProvider.isLoading ? null : () async {
                              if (_formKey.currentState!.validate()) {
                                // Call Backend
                                final error = await authProvider.loginFaculty(
                                  _idController.text.trim(), 
                                  _passwordController.text.trim()
                                );

                                if (!mounted) return;

                                if (error == null) {
                                  // SUCCESS
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: const Text("Login Successful!"), backgroundColor: _themeColor),
                                  );
                                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const FacultyDashboard()));
                                } else {
                                  // ERROR (Record not found, Pending, Invalid Pass, etc.)
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(error), backgroundColor: Colors.red),
                                  );
                                }
                              }
                            },
                            child: authProvider.isLoading 
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text("FACULTY LOGIN", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Don't have an account? ", style: TextStyle(color: Colors.grey[700])),
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FacultyRegisterPage())),
                        child: Text("Register", style: TextStyle(color: _themeColor, fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                    ],
                  ),

                  const SizedBox(height: 40),
                  Text("© Campus Portal Faculty v1.0", style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Reuse the formatter from Registration Page for better UX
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
    return newValue.copyWith(text: formatted, selection: TextSelection.collapsed(offset: formatted.length));
  }
}