import 'package:flutter/material.dart';
import 'package:home_nursing_platform/features/request_screens/screens/arabic_formatters%20.dart';

import '../../../core/colors/colors.dart';
import '../../patient_screens/shared_widgets/custom_widget.dart';
import '../../request_screens/models/request_model.dart';

class VisitAddressScreen extends StatefulWidget {
  const VisitAddressScreen({
    super.key,
    required this.request,
    required this.nurseName,
    this.currentAddress,
  });

  final PatientRequest request;

  final String nurseName;

  final String? currentAddress;

  @override
  State<VisitAddressScreen> createState() => _VisitAddressScreenState();
}

class _VisitAddressScreenState extends State<VisitAddressScreen> {
  final _formKey = GlobalKey<FormState>();

  final _street = TextEditingController();
  final _building = TextEditingController();
  final _floorApartment = TextEditingController();
  final _landmark = TextEditingController();
  final _instructions = TextEditingController();

  @override
  void dispose() {
    _street.dispose();
    _building.dispose();
    _floorApartment.dispose();
    _landmark.dispose();
    _instructions.dispose();
    super.dispose();
  }

  // ───────────── Data ─────────────

  String _shortId(String id) => id.length > 6 ? id.substring(0, 6) : id;

  String get _requestLine {
    final r = widget.request;
    final when = r.scheduledAt;
    return [
      'طلب #${_shortId(r.id)}',
      r.title,
      if (when != null) formatDayAndTime(when),
    ].join(' · ');
  }

  String? _required(String? value, String message) =>
      (value == null || value.trim().isEmpty) ? message : null;

  String _composeAddress() {
    final lines = <String>[
      '${_street.text.trim()}، عمارة ${_building.text.trim()}',
      _floorApartment.text.trim(),
      if (_landmark.text.trim().isNotEmpty)
        'علامة مميزة: ${_landmark.text.trim()}',
      if (_instructions.text.trim().isNotEmpty)
        'تعليمات الوصول: ${_instructions.text.trim()}',
    ];
    return lines.join('\n');
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _composeAddress());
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
              'عنوان الزيارة',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: kNavy,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              // TODO: صفحة الدعم الفني
            },
            child: Container(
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
          ),
        ],
      ),
    );
  }

  Widget _buildNurseChip() {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFE6F6EC),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '${widget.nurseName} قبل الزيارة',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E8E4E),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              'قبل قبول الممرض، بيظهر الشارع أو الحي فقط. بعد قبوله، '
                  'يستلم الممرض المقبول وحده عنوانك التفصيلي لتقديم الزيارة.',
              style: TextStyle(fontSize: 12.5, color: kGrey, height: 1.6),
            ),
          ),
          SizedBox(width: 10),
          Icon(Icons.verified_user_outlined, size: 20, color: kBlue),
        ],
      ),
    );
  }

  Widget _buildCurrentAddress(String address) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'العنوان المحفوظ حالياً',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            address,
            style: const TextStyle(fontSize: 12.5, color: kGrey, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: kNavy,
        ),
      ),
    );
  }

  Widget _buildCityField() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Text(
        widget.request.cityAndDistrict,
        style: const TextStyle(fontSize: 14, color: kNavy),
      ),
    );
  }

  Widget _buildForm() {
    final saved = widget.currentAddress;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildNurseChip(),
          const SizedBox(height: 10),
          const Text(
            'دلوقتي تقدري تشاركي عنوانك',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _requestLine,
            style: const TextStyle(fontSize: 11.5, color: kGrey),
          ),
          const SizedBox(height: 14),
          _buildInfoBox(),
          if (saved != null && saved.isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildCurrentAddress(saved),
          ],
          const SizedBox(height: 16),

          _label('المدينة والمنطقة'),
          _buildCityField(),
          const SizedBox(height: 14),

          _label('الشارع'),
          TextFormField(
            controller: _street,
            textInputAction: TextInputAction.next,
            validator: (v) => _required(v, 'اكتبي اسم الشارع'),
            style: const TextStyle(fontSize: 14, color: kNavy),
            decoration: appInputDecoration('مثال: شارع الجمهورية'),
          ),
          const SizedBox(height: 14),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('رقم العمارة'),
                    TextFormField(
                      controller: _building,
                      textInputAction: TextInputAction.next,
                      validator: (v) => _required(v, 'اكتبي رقم العمارة'),
                      style: const TextStyle(fontSize: 14, color: kNavy),
                      decoration: appInputDecoration('مثال: 12'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('الدور والشقة'),
                    TextFormField(
                      controller: _floorApartment,
                      textInputAction: TextInputAction.next,
                      validator: (v) => _required(v, 'اكتبي الدور والشقة'),
                      style: const TextStyle(fontSize: 14, color: kNavy),
                      decoration: appInputDecoration('الدور 2 · شقة 4'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          _label('علامة مميزة (اختياري)'),
          TextFormField(
            controller: _landmark,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 14, color: kNavy),
            decoration: appInputDecoration('مثال: بجوار صيدلية الحي'),
          ),
          const SizedBox(height: 14),

          _label('تعليمات الوصول (اختياري)'),
          TextFormField(
            controller: _instructions,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            minLines: 3,
            maxLines: 4,
            style: const TextStyle(fontSize: 14, color: kNavy),
            decoration: appInputDecoration(
              'مثال: اتصل عند الوصول، مدخل العمارة من الشارع الرئيسي.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'بالتأكيد، بتوافقي على مشاركة هذا العنوان مع ${widget.nurseName}.',
                style: const TextStyle(fontSize: 11.5, color: kGrey),
              ),
              const SizedBox(height: 10),
              PrimaryButton(text: 'تأكيد ومشاركة العنوان', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      // الزرار جوه الـ body علشان يطلع فوق الكيبورد.
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [_buildForm()],
                  ),
                ),
                _buildBottomBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
