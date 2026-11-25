import 'package:flutter/material.dart';
import 'role.dart';
import '../../authentication/auth_repository.dart';
import '../patient_screens/repositories/patient_repository.dart';
import '../patient_screens/screens/main_patient.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, PostgrestException;
// ============================================================================
// 1. MAIN ENTRY POINT & APP ROOT
// ============================================================================

/// Application entry point
void main() {
  runApp(const MyApp());
}

/// Root widget of the application, configures global theme and initial screen
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // Hides the DEBUG banner
      title: 'رعاية - Nursing Platform',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.white, // Default background color
      ),
      home: const LoginScreen(), // Initial screen loaded on startup
    );
  }
}

// ============================================================================
// 2. DESIGN TOKENS (APP COLORS)
// ============================================================================

/// Centralized color palette for consistent UI styling across the app
abstract class AppColors {
  static const primary = Color(
    0xFF1E6FE0,
  ); // Primary brand color for buttons and highlights
  static const navy = Color(0xFF0F2A5C); // Dark navy for titles and main text
  static const grey = Color(0xFF8A94A6); // Neutral grey for subtext and icons
  static const border = Color(0xFFE3E8EF); // Border color for input fields
  static const softBlue = Color(
    0xFFEAF2FE,
  ); // Light blue background for icon containers
  static const white = Colors.white; // Standard white
}

// ============================================================================
// 3. LOGIN SCREEN - UI & STATE MANAGEMENT
// ============================================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // --- Controllers & State Variables ---
  final _formKey = GlobalKey<FormState>(); // Form key for validation state
  final _userController =
      TextEditingController(); // Controller for username/email input
  final _passwordController =
      TextEditingController(); // Controller for password input
  bool _obscure = true; // Password visibility toggle state
  final _authRepo = AuthRepository();
  final _patientRepo = PatientRepository();
  bool _isLoading = false;
  @override
  void dispose() {
    // Clean up controllers to avoid memory leaks
    _userController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // --- Actions ---
  Future<void> _onLogin() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;
    _isLoading = true;

    try {
      final res = await _authRepo.loginWithPassword(
        _userController.text.trim(),
        _passwordController.text,
      );

      final user = res.user;
      if (user == null) {
        _showMessage('تعذر تسجيل الدخول');
        return;
      }

      final patient = await _patientRepo.getPatientProfile(user.id);

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => MainPatientScreen(patient: patient)),
            (route) => false,
      );
    } on AuthException {
      _showMessage('الإيميل أو كلمة المرور غير صحيحة');
    } on PostgrestException {
      _showMessage('مش لاقيين بيانات المريض لهذا الحساب');
    } catch (_) {
      _showMessage('حدث خطأ، حاول مجدداً');
    } finally {
      _isLoading = false;
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection:
          TextDirection.rtl, // Set overall layout direction to RTL for Arabic
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

                  // Top navigation header bar
                  _TopBar(onBack: () => Navigator.maybePop(context)),

                  const SizedBox(height: 32),

                  // Header text section
                  const Text(
                    'أهلًا بك في رِعاية',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'خطوة بسيطة، ونوصلك برعاية موثوقة قريبة منك.',
                    style: TextStyle(fontSize: 12, color: AppColors.grey),
                  ),

                  const SizedBox(height: 28),

                  // Username / Email input field
                  const _FieldLabel('اسم المستخدم او البريد الالكتروني'),
                  const SizedBox(height: 8),
                  AppTextField(
                    controller: _userController,
                    hint: 'Alexm@gmail.com',
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'هذا الحقل مطلوب'
                        : null,
                  ),

                  const SizedBox(height: 20),

                  // Password input field with visibility toggle icon
                  const _FieldLabel('كلمة المرور'),
                  const SizedBox(height: 8),
                  AppTextField(
                    controller: _passwordController,
                    hint: '••••••••',
                    obscureText: _obscure,
                    suffix: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: AppColors.grey,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    validator: (v) => (v == null || v.length < 8)
                        ? 'كلمة المرور يجب ألا تقل عن 8 أحرف'
                        : null,
                  ),

                  const SizedBox(height: 24),

                  // Forgot password button
                  Center(
                    child: TextButton(
                      onPressed: () {
                        // TODO: Navigate to forgot password screen
                      },
                      child: const Text(
                        'هل نسيت كلمة المرور؟',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Primary submit button
                  PrimaryButton(text: 'تسجيل الدخول', onPressed: _onLogin),

                  const SizedBox(height: 12),

                  // Sign up navigation link
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const RoleScreen(),
                          ),
                        );
                      },
                      child: const Text(
                        'ليس لديك حساب؟ إنشاء حساب جديد',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Terms and privacy disclaimer
                  const Center(
                    child: Text(
                      'بالمتابعة، أنت توافق على شروط الاستخدام\nوسياسة الخصوصية',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.6,
                        color: AppColors.grey,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 4. PRIVATE LOCAL WIDGETS (EXCLUSIVELY USED IN LOGIN SCREEN)
// ============================================================================

/// Top app bar displaying back button, screen title, and support action
class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: onBack,
          child: const Icon(
            Icons.arrow_forward,
            color: AppColors.navy,
            size: 26,
          ),
        ),
        const Expanded(
          child: Text(
            'تسجيل الدخول',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ),
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.headset_mic_outlined,
            size: 18,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

/// Helper widget to render bold form field labels
class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.navy,
      ),
    );
  }
}

// ============================================================================
// 5. REUSABLE CUSTOM WIDGETS (GLOBAL SHARED WIDGETS)
// ============================================================================

/// Custom reusable text form field supporting validation, obscure text, and icons
class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool obscureText;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const AppTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.obscureText = false,
    this.suffix,
    this.keyboardType,
    this.validator,
  });

  // Helper method for standard rounded input borders
  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(fontSize: 13, color: AppColors.navy),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.grey),
        suffixIcon: suffix,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        enabledBorder: _border(AppColors.border),
        focusedBorder: _border(AppColors.primary),
        errorBorder: _border(Colors.red),
        focusedErrorBorder: _border(Colors.red),
      ),
    );
  }
}

/// Custom reusable primary button widget
class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;

  const PrimaryButton({super.key, required this.text, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
