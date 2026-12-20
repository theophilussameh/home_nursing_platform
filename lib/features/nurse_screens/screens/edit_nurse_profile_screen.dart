import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/models/nurse_model.dart';
import 'package:home_nursing_platform/features/nurse_screens/repositories/nurse_repository.dart';

class EditNurseProfileScreen extends StatefulWidget {
  const EditNurseProfileScreen({
    super.key,
    required this.nurse,
    this.repository,
  });

  final Nurse nurse;
  final NurseRepository? repository;

  @override
  State<EditNurseProfileScreen> createState() => _EditNurseProfileScreenState();
}

class _EditNurseProfileScreenState extends State<EditNurseProfileScreen> {
  late final NurseRepository _repo = widget.repository ?? NurseRepository();
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _districtCtrl;
  late final TextEditingController _phoneCtrl;
  late String _gender;

  bool _saving = false;

  /// لو قيمة الـ gender المتخزنة مختلفة عن دول، بتتضاف تلقائيًا للقائمة.
  static const _genderOptions = ['ذكر', 'أنثى'];

  @override
  void initState() {
    super.initState();
    final n = widget.nurse;
    _nameCtrl = TextEditingController(text: n.fullName);
    _ageCtrl = TextEditingController(text: n.age.toString());
    _cityCtrl = TextEditingController(text: n.city);
    _districtCtrl = TextEditingController(text: n.district);
    _phoneCtrl = TextEditingController(text: n.phoneNumber);
    _gender = n.gender;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _cityCtrl.dispose();
    _districtCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      final updated = await _repo.updateNurseProfile(
        userId: widget.nurse.id,
        fullName: _nameCtrl.text.trim(),
        age: int.parse(_ageCtrl.text.trim()),
        gender: _gender,
        city: _cityCtrl.text.trim(),
        district: _districtCtrl.text.trim(),
        phoneNumber: _phoneCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر حفظ التعديلات، حاول مرة تانية')),
      );
    }
  }

  InputDecoration _decoration(String label) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: kGrey, fontSize: 13),
      floatingLabelStyle: const TextStyle(color: kBlue),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: border(kBorder),
      focusedBorder: border(kBlue, 1.5),
      errorBorder: border(const Color(0xFFB91C1C)),
      focusedErrorBorder: border(const Color(0xFFB91C1C), 1.5),
      disabledBorder: border(kBorder),
      filled: true,
      fillColor: Colors.white,
    );
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'الحقل ده مطلوب' : null;

  String? _validateAge(String? v) {
    final age = int.tryParse((v ?? '').trim());
    if (age == null) return 'اكتب السن بالأرقام';
    if (age < 18 || age > 70) return 'السن لازم يكون بين 18 و 70';
    return null;
  }

  String? _validatePhone(String? v) {
    final phone = (v ?? '').trim();
    if (!RegExp(r'^01[0125]\d{8}$').hasMatch(phone)) {
      return 'اكتب رقم موبايل مصري صحيح (11 رقم)';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final genders = {..._genderOptions, _gender}.toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          iconTheme: const IconThemeData(color: kNavy),
          title: const Text(
            'تعديل الملف الشخصي',
            style: TextStyle(
              color: kNavy,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: _decoration('الاسم بالكامل'),
                          textInputAction: TextInputAction.next,
                          validator: _required,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _ageCtrl,
                                decoration: _decoration('السن'),
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(2),
                                ],
                                textInputAction: TextInputAction.next,
                                validator: _validateAge,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _gender,
                                decoration: _decoration('النوع'),
                                items: [
                                  for (final g in genders)
                                    DropdownMenuItem(value: g, child: Text(g)),
                                ],
                                onChanged: (v) {
                                  if (v != null) setState(() => _gender = v);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _cityCtrl,
                          decoration: _decoration('المدينة'),
                          textInputAction: TextInputAction.next,
                          validator: _required,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _districtCtrl,
                          decoration: _decoration('الحي / المنطقة'),
                          textInputAction: TextInputAction.next,
                          validator: _required,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phoneCtrl,
                          decoration: _decoration('رقم الموبايل'),
                          keyboardType: TextInputType.phone,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.right,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(11),
                          ],
                          textInputAction: TextInputAction.done,
                          validator: _validatePhone,
                          onFieldSubmitted: (_) => _save(),
                        ),
                        const SizedBox(height: 16),
                        // الإيميل للعرض بس، مش بيتعدل من هنا
                        TextFormField(
                          initialValue: widget.nurse.email,
                          enabled: false,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.right,
                          decoration: _decoration('البريد الإلكتروني'),
                          style: const TextStyle(color: kGrey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kBlue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: kBlue.withOpacity(0.6),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'حفظ التعديلات',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
