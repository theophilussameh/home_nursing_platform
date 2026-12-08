import 'package:flutter/material.dart';
import 'role.dart';
import '../../core/colors/colors.dart';
import '../patient_screens/shared_widgets/custom_widget.dart';
import '../../authentication/auth_repository.dart';
import '../patient_screens/repositories/patient_repository.dart';
import '../patient_screens/screens/main_patient.dart';
import '../nurse_screens/repositories/nurse_repository.dart';
import '../nurse_screens/screens/nurse_home.dart';

import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, PostgrestException, Supabase;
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
      debugShowCheckedModeBanner: false,
      title: 'رعاية - Nursing Platform',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const LoginScreen(),
    );
  }
}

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
  final _authRepo = AuthRepository();
  final _patientRepo = PatientRepository();
  final _nurseRepo = NurseRepository();
  bool _isLoading = false;
  @override
  void dispose() {
    _userController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

 // --- Actions ---
  Future<void> _onLogin() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;
    setState(() => _isLoading = true);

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

      // 1) جرّب مريض
      final patient = await _patientRepo.findPatientProfile(user.id);
      if (patient != null) {
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => MainPatientScreen(patient: patient),
          ),
          (route) => false,
        );
        return;
      }

      // 2) لو مش مريض جرّب ممرض
      final nurse = await _nurseRepo.findNurseProfile(user.id);
      if (nurse != null) {
        final statusInfo = await _nurseRepo.getNurseStatus(user.id);
        if (!mounted) return;

        switch (statusInfo.status) {
          case 'approved':
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => NurseHomeScreen(nurse: nurse)),
              (route) => false,
            );
          case 'rejected':
            await Supabase.instance.client.auth.signOut();
            final reason = statusInfo.rejectionReason;
            _showMessage(
              reason == null || reason.isEmpty
                  ? 'تم رفض طلب تسجيلك'
                  : 'تم رفض طلب تسجيلك: $reason',
            );
          default: // pending
            await Supabase.instance.client.auth.signOut();
            _showMessage('حسابك لسه قيد المراجعة من الإدارة');
        }
        return;
      }

      // 3) مش موجود في أي جدول
      await Supabase.instance.client.auth.signOut();
      _showMessage('الحساب ده مش مسجل كمريض أو ممرض');
    } on AuthException {
      _showMessage('الإيميل أو كلمة المرور غير صحيحة');
    } on PostgrestException {
      _showMessage('حصل خطأ في قراءة البيانات');
    } catch (_) {
      _showMessage('حدث خطأ، حاول مجدداً');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

                  _TopBar(onBack: () => Navigator.maybePop(context)),

                  const SizedBox(height: 32),

                  const Text(
                    'أهلًا بك في رِعاية',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: kNavy,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'خطوة بسيطة، ونوصلك برعاية موثوقة قريبة منك.',
                    style: TextStyle(fontSize: 12, color: kGrey),
                  ),

                  const SizedBox(height: 28),

                  AppTextField(
                    label: 'اسم المستخدم او البريد الالكتروني',
                    hint: 'Alexm@gmail.com',
                    controller: _userController,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'هذا الحقل مطلوب'
                        : null,
                  ),

                  const SizedBox(height: 20),

                  AppPasswordField(
                    label: 'كلمة المرور',
                    hint: '••••••••',
                    controller: _passwordController,
                    validator: (v) => (v == null || v.length < 8)
                        ? 'كلمة المرور يجب ألا تقل عن 8 أحرف'
                        : null,
                  ),

                  const SizedBox(height: 24),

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
                          color: kBlue,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  PrimaryButton(text: 'تسجيل الدخول', onPressed: _onLogin),

                  const SizedBox(height: 12),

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
                          color: kBlue,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Center(
                    child: Text(
                      'بالمتابعة، أنت توافق على شروط الاستخدام\nوسياسة الخصوصية',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, height: 1.6, color: kGrey),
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

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;

  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: onBack,
          child: const Icon(Icons.arrow_forward, color: kNavy, size: 26),
        ),

        const Expanded(
          child: Text(
            'تسجيل الدخول',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: kNavy,
            ),
          ),
        ),

        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: kSelectedBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.headset_mic_outlined, size: 18, color: kBlue),
        ),
      ],
    );
  }
}
