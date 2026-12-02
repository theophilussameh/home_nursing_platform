import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_nursing_platform/authentication/auth_repository.dart';
import 'package:home_nursing_platform/features/patient_screens/models/patient_model.dart';
import 'package:home_nursing_platform/features/patient_screens/repositories/patient_repository.dart';
import 'package:home_nursing_platform/features/patient_screens/screens/main_patient.dart';
import 'package:home_nursing_platform/features/starting_screens/otp.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import '../shared_widgets/custom_widget.dart';
import '../../../core/colors/colors.dart';

class PatientSignupScreen extends StatefulWidget {
  const PatientSignupScreen({super.key});

  @override
  State<PatientSignupScreen> createState() => _PatientSignupScreenState();
}

class _PatientSignupScreenState extends State<PatientSignupScreen> {
  final _authRepo = AuthRepository();
  final _patientRepo = PatientRepository();
  final _formKey = GlobalKey<FormState>();
  final _cityController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ───────────── Validation ─────────────

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) return 'اكتب اسمك بالكامل';
    if (value.trim().length < 3) return 'مطلوب الاسم بالكامل';
    return null;
  }

  String? _validateCity(String? value) {
    if (value == null || value.trim().isEmpty) return 'اكتب المدينة والمنطقة';
    if (value.trim().length < 3) return 'اكتب المدينة والمنطقة بشكل أوضح';
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) return 'اكتب رقم الموبايل';
    if (!RegExp(r'^01\d{9}$').hasMatch(value.trim())) {
      return 'رقم الموبايل يكون 11 رقم ويبدأ بـ 01';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'اكتب بريدك الإلكتروني';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
      return 'البريد الإلكتروني غير صحيح';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'ادخل كلمة المرور';
    if (value.length < 8) return 'كلمة المرور 8 خانات على الأقل';
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) return 'أكّد كلمة المرور';
    if (value != _passwordController.text) return 'كلمتا المرور غير متطابقتين';
    return null;
  }

  // ───────────── Submit ─────────────

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();

      final res = await _authRepo.signUpWithPassword(
        email,
        _passwordController.text,
      );

      final user = res.user;
      // لو الإيميل متسجل قبل كده، Supabase مبيرميش error، بيرجّع identities فاضية
      if (user == null || (user.identities?.isEmpty ?? false)) {
        _showMessage('الإيميل ده مسجل قبل كده');
        return;
      }

      final patient = Patient(
        id: user.id,
        fullName: _nameController.text.trim(),
        cityAndDistrict: _cityController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        email: email,
      );

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpScreen(
            email: email,
            // بيتنفذ بعد نجاح التحقق من الكود
            onVerified: () => _patientRepo.registerPatientProfile(patient),
            onDone: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (_) => MainPatientScreen(patient: patient),
                ),
                (route) => false,
              );
            },
          ),
        ),
      );
    } on AuthException catch (e) {
      _showMessage(_authErrorMessage(e));
    } catch (_) {
      _showMessage('حدث خطأ، حاول مجدداً');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _authErrorMessage(AuthException e) {
    switch (e.code) {
      case 'user_already_exists':
        return 'الإيميل ده مسجل قبل كده';
      case 'weak_password':
        return 'كلمة المرور ضعيفة';
      case 'over_email_send_rate_limit':
        return 'حاولت كتير، استنى شوية وجرّب تاني';
      default:
        return 'حدث خطأ، حاول مجدداً';
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ───────────── ui ─────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: kNavy),
            onPressed: () => Navigator.pop(context),
          ),
          const Expanded(
            child: Text(
              'إنشاء حساب مريض',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: kNavy,
              ),
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFE3EEFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.headset_mic_outlined,
              color: kBlue,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBox() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_outlined, size: 20, color: kBlue),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'العنوان التفصيلي مش مطلوب دلوقتي، هنشاركه فقط مع الممرض بعد قبول الزيارة.',
              style: TextStyle(fontSize: 12.5, color: kGrey, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'أهلًا بك في رِعاية',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'خطوة بسيطة، ونوصّلك برعاية قريبة منك.',
            style: TextStyle(fontSize: 13.5, color: kGrey),
          ),
          const SizedBox(height: 24),
          AppTextField(
            label: 'الاسم بالكامل',
            hint: 'اكتب اسمك',
            controller: _nameController,
            keyboardType: TextInputType.name,
            validator: _validateName,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'المدينة والمنطقة',
            hint: 'مثال: أسيوط · شارع الجمهورية',
            controller: _cityController,
            keyboardType: TextInputType.streetAddress,
            validator: _validateCity,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'رقم الموبايل',
            hint: '01xxxxxxxxx',
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(11),
            ],
            validator: _validatePhone,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'البريد الإلكتروني',
            hint: 'sample@gmail.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            validator: _validateEmail,
          ),
          const SizedBox(height: 16),
          AppPasswordField(
            label: 'كلمة المرور',
            hint: '8 خانات على الأقل',
            controller: _passwordController,
            validator: _validatePassword,
          ),
          const SizedBox(height: 16),
          AppPasswordField(
            label: 'تأكيد كلمة المرور',
            hint: 'أعد كتابة كلمة المرور',
            controller: _confirmPasswordController,
            validator: _validateConfirmPassword,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 16),
          _buildInfoBox(),
        ],
      ),
    );
  }

  Widget _buildBottom() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      child: Column(
        children: [
          const Text(
            'سيتم إرسال كود تأكيد من خلال البريد الإلكتروني',
            style: TextStyle(fontSize: 11.5, color: kGrey),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            text: 'تأكيد التسجيل',
            isLoading: _isLoading,
            onPressed: _isLoading ? null : _submit,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                    child: _buildForm(),
                  ),
                ),
                _buildBottom(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
