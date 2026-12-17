import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/patient_screens/models/patient_model.dart';
import 'package:home_nursing_platform/features/patient_screens/repositories/patient_repository.dart';
import 'package:home_nursing_platform/features/patient_screens/shared_widgets/custom_widget.dart';
import 'package:home_nursing_platform/features/patient_screens/shared_widgets/patient_bottom_bar.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

class EditPprofileScreen extends StatefulWidget {
  const EditPprofileScreen({super.key, required this.patient});
  final Patient patient;

  @override
  State<EditPprofileScreen> createState() => _EditPprofileScreen();
}

class _EditPprofileScreen extends State<EditPprofileScreen> {
  final _repo = PatientRepository();
  final _formKey = GlobalKey<FormState>();

  late final _nameController = TextEditingController(
    text: widget.patient.fullName,
  );
  late final _cityController = TextEditingController(
    text: widget.patient.cityAndDistrict,
  );
  late final _phoneController = TextEditingController(
    text: widget.patient.phoneNumber,
  );
  late final _emailController = TextEditingController(
    text: widget.patient.email,
  );

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  // ───────────── Validation  ─────────────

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

  // ───────────── Save ─────────────

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    final city = _cityController.text.trim();
    final phone = _phoneController.text.trim();

    final unchanged =
        name == widget.patient.fullName &&
        city == widget.patient.cityAndDistrict &&
        phone == widget.patient.phoneNumber;
    if (unchanged) {
      _showMessage('مفيش تغييرات علشان تتحفظ');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final saved = await _repo.updatePatientProfile(
        Patient(
          id: widget.patient.id,
          fullName: name,
          cityAndDistrict: city,
          phoneNumber: phone,
          email: widget.patient.email, // الإيميل مبيتغيّرش من هنا
        ),
      );

      if (!mounted) return;
      _showMessage('تم حفظ التعديلات');
      // بنرجّع المريض بعد التعديل للصفحة اللي فتحت الصفحة دي.
      Navigator.pop(context, saved);
    } on PostgrestException {
      _showMessage('حصل خطأ أثناء حفظ التعديلات، حاول تاني');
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

  // ───────────── ui ─────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: kNavy),
            onPressed: () => Navigator.maybePop(context),
          ),
          const Expanded(
            child: Text(
              'تعديل بياناتك',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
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

  Widget _buildEmailField() {
    return _LabeledField(
      label: 'البريد الإلكتروني',
      child: TextFormField(
        controller: _emailController,
        enabled: false,
        style: const TextStyle(fontSize: 14, color: kGrey),
        decoration: appInputDecoration('').copyWith(
          fillColor: const Color(0xFFF4F6F9),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kBorder),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        children: [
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
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(11),
            ],
            validator: _validatePhone,
          ),
          const SizedBox(height: 16),
          _buildEmailField(),
          const SizedBox(height: 8),
          const Text(
            'البريد الإلكتروني مرتبط بحسابك ومينفعش يتغيّر من هنا.',
            style: TextStyle(fontSize: 12, color: kGrey, height: 1.6),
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
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                _buildHeader(),
                Expanded(child: _buildForm()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: PrimaryButton(
                    text: 'حفظ التعديلات',
                    isLoading: _isLoading,
                    onPressed: _isLoading ? null : _save,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      // تاب "حسابي" هو المختار في الصفحة دي.
      bottomNavigationBar: PatientBottomBar(
        currentIndex: 3,
        patient: widget.patient,
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: kNavy,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}
