import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

// AppColors and PrimaryButton come from the login file (same folder).
import '../../starting_screens/login_screen.dart';

enum Gender { male, female }

class NurseSignupScreen extends StatefulWidget {
  const NurseSignupScreen({super.key});

  @override
  State<NurseSignupScreen> createState() => _NurseSignupScreenState();
}

class _NurseSignupScreenState extends State<NurseSignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  final _picker = ImagePicker();

  Gender _gender = Gender.male;
  String? _city;
  PickedImage? _nationalId;
  PickedImage? _nursingCard;
  bool _submitted = false; // to show "image required" errors after first submit

  // TODO: replace with data from your backend
  static const _cities = [
    'أسيوط - شارع الجمهورية',
    'أسيوط - الوليدية',
    'القاهرة - مدينة نصر',
    'الجيزة - الدقي',
    'الإسكندرية - سموحة',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<PickedImage?> _pickImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (file == null) return null;
    return PickedImage(name: file.name, bytes: await file.readAsBytes());
  }

  void _onSubmit() {
    setState(() => _submitted = true);
    final formOk = _formKey.currentState!.validate();
    final imagesOk = _nationalId != null && _nursingCard != null;
    if (!formOk || !imagesOk) return;

    // TODO: send data to your backend / auth cubit, then go to OtpScreen
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        _TopBar(
                          title: 'إنشاء حساب ممرض',
                          onBack: () => Navigator.maybePop(context),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'ابدأ رحلتك مع رِعاية',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'كمّل بياناتك علشان نراجع ترخيصك بأمان.',
                          style: TextStyle(fontSize: 12, color: AppColors.grey),
                        ),
                        const SizedBox(height: 20),

                        // Full name
                        const _FieldLabel('الاسم بالكامل'),
                        _InputField(
                          controller: _nameController,
                          hint: 'أحمد حسن محمود',
                          validator: (v) => (v == null || v.trim().length < 3)
                              ? 'من فضلك اكتب الاسم بالكامل'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // Age + Gender
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _FieldLabel('العمر'),
                                  _InputField(
                                    controller: _ageController,
                                    hint: '29 سنة',
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(2),
                                    ],
                                    validator: (v) {
                                      final age = int.tryParse(v ?? '');
                                      if (age == null || age < 18) {
                                        return 'العمر غير صحيح';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _FieldLabel('النوع'),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _GenderChip(
                                          label: 'ذكر',
                                          selected: _gender == Gender.male,
                                          onTap: () => setState(
                                            () => _gender = Gender.male,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _GenderChip(
                                          label: 'أنثى',
                                          selected: _gender == Gender.female,
                                          onTap: () => setState(
                                            () => _gender = Gender.female,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // City
                        const _FieldLabel('المدينة والمنطقة'),
                        DropdownButtonFormField<String>(
                          value: _city,
                          isExpanded: true,
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            color: AppColors.grey,
                          ),
                          decoration: _decoration(
                            hint: 'اختر المدينة والمنطقة',
                          ),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.navy,
                          ),
                          items: _cities
                              .map(
                                (c) =>
                                    DropdownMenuItem(value: c, child: Text(c)),
                              )
                              .toList(),
                          onChanged: (v) => setState(() => _city = v),
                          validator: (v) =>
                              v == null ? 'من فضلك اختر المنطقة' : null,
                        ),
                        const SizedBox(height: 16),

                        // National ID upload
                        const _FieldLabel('صورة بطاقة الرقم القومي'),
                        _UploadBox(
                          image: _nationalId,
                          showError: _submitted && _nationalId == null,
                          onPick: () async {
                            final img = await _pickImage();
                            if (img != null) setState(() => _nationalId = img);
                          },
                          onRemove: () => setState(() => _nationalId = null),
                        ),
                        const SizedBox(height: 16),

                        // Nursing syndicate card upload
                        const _FieldLabel('صورة كارنيه نقابة التمريض'),
                        _UploadBox(
                          image: _nursingCard,
                          showError: _submitted && _nursingCard == null,
                          onPick: () async {
                            final img = await _pickImage();
                            if (img != null) setState(() => _nursingCard = img);
                          },
                          onRemove: () => setState(() => _nursingCard = null),
                        ),
                        const SizedBox(height: 16),

                        // Phone
                        const _FieldLabel('رقم الموبايل'),
                        _InputField(
                          controller: _phoneController,
                          hint: '01234567890',
                          prefixIcon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          textDirection: TextDirection.ltr,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(11),
                          ],
                          validator: (v) =>
                              RegExp(r'^01[0125][0-9]{8}$').hasMatch(v ?? '')
                              ? null
                              : 'رقم الموبايل غير صحيح',
                        ),
                        const SizedBox(height: 16),

                        // Email
                        const _FieldLabel('البريد الإلكتروني'),
                        _InputField(
                          controller: _emailController,
                          hint: 'أضف بريدك الإلكتروني',
                          prefixIcon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) =>
                              RegExp(
                                r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                              ).hasMatch((v ?? '').trim())
                              ? null
                              : 'البريد الإلكتروني غير صحيح',
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),

              // Fixed bottom bar with the submit button
              const Divider(height: 1, color: AppColors.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                child: PrimaryButton(
                  text: 'تأكيد التسجيل',
                  onPressed: _onSubmit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ---------- Helpers ----------
class PickedImage {
  final String name;
  final Uint8List bytes;
  const PickedImage({required this.name, required this.bytes});
}

OutlineInputBorder _border(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );

InputDecoration _decoration({required String hint, IconData? prefixIcon}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 13, color: AppColors.grey),
    prefixIcon: prefixIcon == null
        ? null
        : Icon(prefixIcon, size: 20, color: AppColors.grey),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: _border(AppColors.border),
    focusedBorder: _border(AppColors.primary),
    errorBorder: _border(Colors.red),
    focusedErrorBorder: _border(Colors.red),
  );
}

class _TopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  const _TopBar({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: onBack,
          child: const Icon(
            Icons.arrow_forward,
            color: AppColors.navy,
            size: 24,
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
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

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.navy,
      ),
    ),
  );
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? prefixIcon;
  final TextInputType? keyboardType;
  final TextDirection? textDirection;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;

  const _InputField({
    required this.controller,
    required this.hint,
    this.prefixIcon,
    this.keyboardType,
    this.textDirection,
    this.inputFormatters,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textDirection: textDirection,
      inputFormatters: inputFormatters,
      validator: validator,
      style: const TextStyle(fontSize: 13, color: AppColors.navy),
      decoration: _decoration(hint: hint, prefixIcon: prefixIcon),
    );
  }
}

class _GenderChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GenderChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.softBlue : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primary : AppColors.grey,
          ),
        ),
      ),
    );
  }
}

/// Dashed upload box. Shows a thumbnail after an image is picked.
class _UploadBox extends StatelessWidget {
  final PickedImage? image;
  final bool showError;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const _UploadBox({
    required this.image,
    required this.showError,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = image != null;
    final borderColor = showError ? Colors.red : AppColors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(14),
          child: CustomPaint(
            painter: _DashedBorderPainter(
              color: borderColor.withValues(alpha: 0.6),
            ),
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  if (hasImage) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        image!.bytes,
                        width: 36,
                        height: 36,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        image!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onRemove,
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                        color: AppColors.grey,
                      ),
                    ),
                  ] else ...[
                    const Expanded(
                      child: Text(
                        'اضغط لرفع صورة واضحة',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.file_upload_outlined,
                      size: 22,
                      color: AppColors.primary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (showError)
          const Padding(
            padding: EdgeInsets.only(top: 6, right: 4),
            child: Text(
              'من فضلك ارفع الصورة',
              style: TextStyle(fontSize: 11, color: Colors.red),
            ),
          ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  const _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)),
      );

    const dash = 6.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) => old.color != color;
}
