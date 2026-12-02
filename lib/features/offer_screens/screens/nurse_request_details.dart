import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/offer_screens/exceptions/business_exception.dart';
import 'package:home_nursing_platform/features/offer_screens/models/offer_model.dart';
import 'package:home_nursing_platform/features/offer_screens/repositories/offer_repository.dart';
import 'package:home_nursing_platform/features/request_screens/models/request_model.dart';

/// تفاصيل طلب المريض + نموذج تقديم عرض الممرض (أو عرض عرضه الحالي مع إلغاءه).
class NurseRequestDetailsScreen extends StatefulWidget {
  const NurseRequestDetailsScreen({
    super.key,
    required this.request,
    required this.nurseId,
  });

  final PatientRequest request;

  /// رقم الممرض الحالي (لازم يساوي auth.uid()).
  final String nurseId;

  @override
  State<NurseRequestDetailsScreen> createState() =>
      _NurseRequestDetailsScreenState();
}

class _NurseRequestDetailsScreenState extends State<NurseRequestDetailsScreen> {
  static const _font = 'Cairo';
  static const _arrivalOptions = [15, 30, 45, 60, 90, 120];

  final _repo = OfferRepository();

  /// السعر المقترح من المريض بيتحط كقيمة مبدئية (لو موجود).
  late final TextEditingController _priceCtrl = TextEditingController(
    text: widget.request.suggestedPrice == null
        ? ''
        : toArabicDigits(widget.request.suggestedPrice!.round().toString()),
  );

  /// مدة الوصول اللي الممرض هيعرضها بالدقائق.
  int _arrivalMinutes = 30;

  /// عرض الممرض الحالي على الطلب ده (pending/accepted) لو موجود.
  Offer? _myOffer;
  bool _loadingOffer = true;

  String? _priceError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadMyOffer();
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMyOffer() async {
    try {
      final o = await _repo.getMyOfferForRequest(
        requestId: widget.request.id,
        nurseId: widget.nurseId,
      );
      if (!mounted) return;
      setState(() {
        _myOffer = o;
        _loadingOffer = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingOffer = false);
    }
  }

  void _toast(String msg) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: _font)),
    ),
  );

  String _errorText(Object e) =>
      e is BusinessException ? e.message : 'حصلت مشكلة، حاول تاني';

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
      await _repo.createOffer(
        requestId: widget.request.id,
        nurseId: widget.nurseId,
        price: price,
        arrivalMinutes: _arrivalMinutes,
      );
      if (!mounted) return;
      _toast('تم إرسال عرضك للمريض');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _toast(_errorText(e));
    }
  }

  Future<void> _onCancelOffer() async {
    final offer = _myOffer!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إلغاء العرض', style: TextStyle(fontFamily: _font)),
          content: Text(
            offer.isAccepted
                ? 'المريض قبل عرضك. لو لغيت، الطلب هيرجع متاح لباقي الممرضين.'
                : 'متأكد إنك عايز تلغي عرضك؟',
            style: const TextStyle(fontFamily: _font),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('رجوع', style: TextStyle(fontFamily: _font)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(
                'إلغاء العرض',
                style: TextStyle(fontFamily: _font, color: Colors.redAccent),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;

    setState(() => _submitting = true);
    try {
      await _repo.cancelOfferByNurse(offer.id);
      if (!mounted) return;
      _toast('تم إلغاء العرض');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _toast(_errorText(e));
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
                      if (r.description.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        const _SectionTitle('المطلوب في الزيارة'),
                        const SizedBox(height: 6),
                        Text(
                          r.description,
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
                      if (_loadingOffer)
                        const Center(
                          child: CircularProgressIndicator(color: kBlue),
                        )
                      else if (_myOffer != null)
                        _buildMyOfferCard(_myOffer!)
                      else ...[
                        const _SectionTitle('قدّم عرضك', size: 18),
                        const SizedBox(height: 14),
                        _fieldLabel('سعر الزيارة'),
                        const SizedBox(height: 8),
                        _buildPriceField(),
                        const SizedBox(height: 16),
                        _fieldLabel('هتوصل في خلال قد إيه؟'),
                        const SizedBox(height: 8),
                        _buildArrivalField(),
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
    final scheduledAt = r.scheduledAt;
    final price = r.suggestedPrice;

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
            r.title,
            style: const TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 8),
          _InfoRow(icon: Icons.location_on_outlined, text: r.cityAndDistrict),
          const SizedBox(height: 6),
          _InfoRow(
            icon: Icons.access_time,
            text: scheduledAt == null
                ? 'الموعد غير محدد'
                : formatScheduleLong(scheduledAt, null),
          ),
          const SizedBox(height: 10),
          Text(
            price == null
                ? 'الميزانية: قابلة للتفاوض'
                : 'الميزانية المقترحة: ${arabicNumber(price)} ج.م',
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

  /// اختيار مدة الوصول بالدقائق.
  Widget _buildArrivalField() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final m in _arrivalOptions)
          ChoiceChip(
            label: Text(
              '${toArabicDigits(m.toString())} دقيقة',
              style: TextStyle(
                fontFamily: _font,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: _arrivalMinutes == m ? Colors.white : kNavy,
              ),
            ),
            selected: _arrivalMinutes == m,
            selectedColor: kBlue,
            backgroundColor: kSelectedBg,
            showCheckmark: false,
            onSelected: (_) => setState(() => _arrivalMinutes = m),
          ),
      ],
    );
  }

  /// كارت عرض الممرض الحالي (بدل الفورم لو قدّم عرض قبل كده).
  Widget _buildMyOfferCard(Offer o) {
    final status = o.isAccepted
        ? 'المريض قبل عرضك ✅'
        : 'عرضك في انتظار رد المريض';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(status, size: 15),
          const SizedBox(height: 8),
          _InfoRow(
            icon: Icons.payments_outlined,
            text: '${arabicNumber(o.price)} ج.م',
          ),
          const SizedBox(height: 6),
          _InfoRow(
            icon: Icons.access_time,
            text:
                'الوصول خلال ${toArabicDigits(o.arrivalMinutes.toString())} دقيقة',
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Submit ─────────────────────────
  Widget _buildSubmitBar() {
    final hasOffer = _myOffer != null;
    final color = hasOffer ? Colors.redAccent : kBlue;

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
          onPressed: (_submitting || _loadingOffer)
              ? null
              : (hasOffer ? _onCancelOffer : _onSubmit),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            disabledBackgroundColor: color.withValues(alpha: 0.5),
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
              : Text(
                  hasOffer ? 'إلغاء العرض' : 'إرسال العرض',
                  style: const TextStyle(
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
