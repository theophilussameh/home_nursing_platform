import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';

/// تفاصيل طلب المريض + نموذج تقديم عرض الممرض.
class NurseRequestDetailsScreen extends StatefulWidget {
  const NurseRequestDetailsScreen({super.key, required this.request});

  final PatientRequest request;

  @override
  State<NurseRequestDetailsScreen> createState() =>
      _NurseRequestDetailsScreenState();
}

class _NurseRequestDetailsScreenState extends State<NurseRequestDetailsScreen> {
  static const _font = 'Cairo';

  late final TextEditingController _priceCtrl = TextEditingController(
    text: widget.request.price == null
        ? ''
        : toArabicDigits(widget.request.price!.round().toString()),
  );

  /// الوقت اللي الممرض هيعرضه (مبدئيًا وقت الطلب).
  late DateTime _offeredTime = widget.request.scheduledAt;

  String? _priceError;
  bool _submitting = false;

  @override
  void dispose() {
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_offeredTime),
    );
    if (picked == null) return;
    setState(() {
      _offeredTime = DateTime(
        _offeredTime.year,
        _offeredTime.month,
        _offeredTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  /// TODO: مكان الربط بالداتا بيز.
  /// ابعت العرض (request.id, price, offeredTime) واحفظه هنا.
  Future<void> _submitOffer({
    required PatientRequest request,
    required int price,
    required DateTime offeredTime,
  }) async {}

  Future<void> _onSubmit() async {
    final price = int.tryParse(fromArabicDigits(_priceCtrl.text.trim()));
    if (price == null || price <= 0) {
      setState(() => _priceError = 'اكتب سعر الزيارة');
      return;
    }
    setState(() {
      _priceError = null;
      _submitting = true;
    });

    try {
      await _submitOffer(
        request: widget.request,
        price: price,
        offeredTime: _offeredTime,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تم إرسال عرضك للمريض',
            style: TextStyle(fontFamily: _font),
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'حصلت مشكلة، حاول تاني',
            style: TextStyle(fontFamily: _font),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopBar(),
                      const SizedBox(height: 16),
                      _buildSummaryCard(r),
                      if (r.notes != null && r.notes!.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        const _SectionTitle('المطلوب في الزيارة'),
                        const SizedBox(height: 6),
                        Text(
                          r.notes!,
                          style: const TextStyle(
                            fontFamily: _font,
                            fontSize: 13,
                            height: 1.6,
                            color: kGrey,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      _buildPrivacyNote(),
                      const SizedBox(height: 20),
                      const _SectionTitle('قدّم عرضك', size: 18),
                      const SizedBox(height: 14),
                      _fieldLabel('سعر الزيارة'),
                      const SizedBox(height: 8),
                      _buildPriceField(),
                      const SizedBox(height: 16),
                      _fieldLabel('الوقت المتاح لك'),
                      const SizedBox(height: 8),
                      _buildTimeField(r),
                      const SizedBox(height: 12),
                      const Text(
                        'السعر يشمل أدوات الغيار والانتقال. هنبلغك لما المريض يقبل العرض.',
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 11,
                          height: 1.6,
                          color: kGrey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _buildSubmitBar(),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Top bar ─────────────────────────
  Widget _buildTopBar() {
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Text(
            'تفاصيل الطلب',
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: kNavy,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_forward, color: kNavy),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: kSelectedBg,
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

  // ───────────────────────── Summary card ─────────────────────────
  Widget _buildSummaryCard(PatientRequest r) {
    final subtitle = [
      if (r.patientName != null) r.patientName!,
      if (r.careType != null) r.careType!,
    ].join(' · ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
        boxShadow: [
          BoxShadow(
            color: kNavy.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            timeAgo(r.createdAt),
            style: const TextStyle(
              fontFamily: _font,
              fontSize: 10,
              color: kGrey,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            r.serviceType,
            style: const TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: kNavy,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                fontFamily: _font,
                fontSize: 12,
                color: kGrey,
              ),
            ),
          ],
          const SizedBox(height: 8),
          _InfoRow(
            icon: Icons.location_on_outlined,
            text: '${r.city} • ${r.district}',
          ),
          const SizedBox(height: 6),
          _InfoRow(
            icon: Icons.access_time,
            text: formatScheduleLong(r.scheduledAt, r.scheduledEndAt),
          ),
          const SizedBox(height: 10),
          Text(
            r.isNegotiable
                ? 'الميزانية: قابلة للتفاوض'
                : 'الميزانية المقترحة: ${arabicNumber(r.price!)} ج.م',
            style: const TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: kBlue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyNote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Text(
              'العنوان الكامل ورقم المريض يظهروا بعد قبول عرضك وتأكيد الزيارة.',
              style: TextStyle(
                fontFamily: _font,
                fontSize: 12,
                height: 1.5,
                color: kNavy,
              ),
            ),
          ),
          SizedBox(width: 10),
          Icon(Icons.shield_outlined, color: kBlue, size: 22),
        ],
      ),
    );
  }

  // ───────────────────────── Form ─────────────────────────
  Widget _fieldLabel(String text) => Text(
    text,
    style: const TextStyle(
      fontFamily: _font,
      fontWeight: FontWeight.w800,
      fontSize: 14,
      color: kNavy,
    ),
  );

  BoxDecoration _fieldDecoration({bool error = false}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: error ? Colors.redAccent : kBorder),
  );

  Widget _buildPriceField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: _fieldDecoration(error: _priceError != null),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]')),
                  ],
                  onChanged: (_) {
                    if (_priceError != null) setState(() => _priceError = null);
                  },
                  style: const TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: kNavy,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'اكتب سعرك',
                    hintStyle: TextStyle(
                      fontFamily: _font,
                      fontSize: 13,
                      color: kGrey,
                    ),
                  ),
                ),
              ),
              const Text(
                'ج.م',
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: kNavy,
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.payments_outlined, color: kGrey, size: 20),
            ],
          ),
        ),
        if (_priceError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _priceError!,
              style: const TextStyle(
                fontFamily: _font,
                fontSize: 11,
                color: Colors.redAccent,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTimeField(PatientRequest r) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: _pickTime,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: _fieldDecoration(),
        child: Row(
          children: [
            Expanded(
              child: Text(
                formatSchedule(_offeredTime, null),
                style: const TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: kNavy,
                ),
              ),
            ),
            const Icon(Icons.access_time, color: kGrey, size: 20),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Submit ─────────────────────────
  Widget _buildSubmitBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kBorder)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _submitting ? null : _onSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: kBlue,
            disabledBackgroundColor: kBlue.withValues(alpha: 0.5),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _submitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'إرسال العرض',
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }
}

// ═════════════════════════ Widgets صغيرة ═════════════════════════

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.size = 16});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: 'Cairo',
      fontWeight: FontWeight.w800,
      fontSize: size,
      color: kNavy,
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: kBlue, size: 16),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12,
              color: kGrey,
            ),
          ),
        ),
      ],
    );
  }
}