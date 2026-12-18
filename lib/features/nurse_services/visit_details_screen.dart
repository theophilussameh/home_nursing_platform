import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/nursebottomnav.dart';
import 'package:home_nursing_platform/features/nurse_services/sharedwidget.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/nurse_services/models/offers_onservices_model.dart';
import 'package:home_nursing_platform/features/offer_screens/exceptions/business_exception.dart';

/// شاشة تفاصيل الزيارة.
/// بتعرض الخدمة والموقع بالتفصيل، وخانة إدخال كود الـ OTP (4 أرقام)
/// اللي بيظهر عند المريض عشان نتأكد إن الممرض وصل.
///
/// [onVerify] بيتأكد من الكود مع الباك إند وبيرجّع true لو صح.
/// لو رمى [BusinessException] (كود غلط / المحاولات خلصت) بنعرض رسالتها
/// زي ما هي، ولو رمى أي exception تاني بنعرض رسالة مشكلة الاتصال.
/// لو الكود صح بنقفل الشاشة ونرجّع true.
/// [onOpenMap] بيفتح الموقع في الخرائط (TODO: url_launcher / maps).
class VisitDetailsScreen extends StatefulWidget {
  const VisitDetailsScreen({
    super.key,
    required this.offer,
    this.onVerify,
    this.onOpenMap,
    this.loadOffer,
    this.onNavTap,
  });

  final ServiceOffer offer;
  final Future<bool> Function(String otp)? onVerify;
  final ValueChanged<ServiceOffer>? onOpenMap;

  /// بيجيب أحدث نسخة من الطلب (عشان العنوان اللي المريض بيضيفه بعد القبول).
  final Future<ServiceOffer?> Function()? loadOffer;

  /// بتتنفذ لما الممرض يدوس على تاب في البوتم ناف (0 الرئيسية، 1 الطلبات،
  /// 2 الرسائل، 3 حسابي). لو مش متمررة بنرجع لأول شاشة (الهوم).
  final ValueChanged<int>? onNavTap;

  @override
  State<VisitDetailsScreen> createState() => _VisitDetailsScreenState();
}

class _VisitDetailsScreenState extends State<VisitDetailsScreen> {
  static const _font = 'Cairo';
  static const _otpLength = 4;

  final _otpCtrl = TextEditingController();
  final _otpFocus = FocusNode();

  bool _verifying = false;
  String? _error;

  late ServiceOffer _offer = widget.offer;
  Timer? _poll;

  /// الكود بأرقام إنجليزي دايمًا (حتى لو اتكتب بأرقام عربي).
  String get _otp => fromArabicDigits(_otpCtrl.text);
  bool get _complete => _otp.length == _otpLength;

  @override
  void initState() {
    super.initState();
    _otpCtrl.addListener(() => setState(() => _error = null));
    _otpFocus.addListener(() => setState(() {}));
    _refreshOffer();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _refreshOffer());
  }

  Future<void> _refreshOffer() async {
    final load = widget.loadOffer;
    if (load == null) return;
    try {
      final fresh = await load();
      if (!mounted || fresh == null) return;
      setState(() => _offer = fresh);
    } catch (e) {
      debugPrint('VisitDetails refresh failed: $e');
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _otpCtrl.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!_complete || _verifying) return;

    final verify = widget.onVerify;
    if (verify == null) {
      // TODO: اربط onVerify بالباك إند (تأكيد الـ OTP).
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('التحقق من الكود لسه مش متوصل')),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _verifying = true);

    String? failure;
    try {
      final ok = await verify(_otp);
      if (!ok) failure = 'الكود غلط. اتأكد منه مع المريض وجرّب تاني.';
    } on BusinessException catch (e) {
      failure = e.message; // كود غلط / المحاولات خلصت (من markNurseArrived)
    } catch (_) {
      failure = 'حصلت مشكلة في الاتصال. جرّب تاني.';
    }
    if (!mounted) return;

    if (failure == null) {
      setState(() => _verifying = false);
      await _showSuccess();
      if (!mounted) return;
      // بنرجّع true، وشاشة العروض بتقفل نفسها وترجّعنا للهوم.
      Navigator.of(context).pop(true);
      return;
    }

    // clear() بيشغّل الـ listener اللي بيمسح الـ error، فبنحط الـ error بعده.
    _otpCtrl.clear();
    setState(() {
      _verifying = false;
      _error = failure;
    });
  }

  /// رسالة النجاح بعد ما الكود يطلع صح.
  Future<void> _showSuccess() {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE6F6EC),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 36,
                    color: Color(0xFF1B8A4B),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'الكود صح',
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: kNavy,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'تم تأكيد وصولك للمريض بنجاح.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 13,
                    height: 1.6,
                    color: kGrey,
                  ),
                ),
              ],
            ),
            actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            actions: [
              PrimaryButton(
                text: 'تمام',
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── UI ─────────────────────────
  @override
  Widget build(BuildContext context) {
    final offer = _offer;
    final hasMap = offer.latitude != null && offer.longitude != null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        bottomNavigationBar: MediaQuery.of(context).viewInsets.bottom > 0
            ? null // نخفيه لما الكيبورد يفتح
            : SafeArea(
                top: false,
                child: NurseBottomNav(
                  currentIndex: 1, // الطلبات
                  onTap: (i) {
                    final onNavTap = widget.onNavTap;
                    if (onNavTap != null) {
                      onNavTap(i);
                    } else {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    }
                  },
                ),
              ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopBar(),
                      const SizedBox(height: 16),

                      // ── الخدمة والمريض ──
                      _Section(
                        title: 'الخدمة المطلوبة',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              offer.serviceName,
                              style: const TextStyle(
                                fontFamily: _font,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: kNavy,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _InfoRow(
                              icon: Icons.person_outline,
                              text: offer.patientName,
                            ),
                            const SizedBox(height: 8),
                            _InfoRow(
                              icon: Icons.credit_card_outlined,
                              text: 'التكلفة: ${arabicNumber(offer.price)} ج.م',
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // ── الموقع ──
                      _Section(
                        title: 'الموقع',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _InfoRow(
                              icon: Icons.location_on_outlined,
                              text: offer.fullAddress ?? offer.address,
                            ),
                            if (offer.fullAddress == null) ...[
                              const SizedBox(height: 8),
                              const _InfoRow(
                                icon: Icons.hourglass_empty,
                                text: 'المريض لسه ما شاركش العنوان التفصيلي',
                              ),
                            ],
                            if (hasMap) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                height: 44,
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      widget.onOpenMap?.call(offer),
                                  icon: const Icon(
                                    Icons.map_outlined,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'افتح الموقع في الخرائط',
                                    style: TextStyle(
                                      fontFamily: _font,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: kBlue,
                                    side: const BorderSide(color: kBlue),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // ── كود التأكيد ──
                      _Section(
                        title: 'كود تأكيد الوصول',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'اطلب من المريض الكود المكوّن من 4 أرقام اللي ظهرله في التطبيق، وادخله هنا عشان نتأكد إنك وصلت.',
                              style: TextStyle(
                                fontFamily: _font,
                                fontSize: 12,
                                height: 1.6,
                                color: kGrey,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildOtpBoxes(),
                            if (_error != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                _error!,
                                style: const TextStyle(
                                  fontFamily: _font,
                                  fontSize: 12,
                                  color: Color(0xFFD64545),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: PrimaryButton(
                  text: 'تأكيد الوصول وبدء الزيارة',
                  isLoading: _verifying,
                  onPressed: _complete && !_verifying ? _confirm : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ٤ مربعات بتتملى من الشمال لليمين، وفوقها TextField شفاف بياخد الكتابة.
  Widget _buildOtpBoxes() {
    final text = _otp;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _otpLength; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                _OtpBox(
                  char: i < text.length ? text[i] : '',
                  active:
                      _otpFocus.hasFocus &&
                      i ==
                          (text.length < _otpLength
                              ? text.length
                              : _otpLength - 1),
                  hasError: _error != null,
                ),
              ],
            ],
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _otpCtrl,
                focusNode: _otpFocus,
                keyboardType: TextInputType.number,
                maxLength: _otpLength,
                showCursor: false,
                enableInteractiveSelection: false,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  _LatinDigitsFormatter(),
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Text(
            'تفاصيل الزيارة',
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: kNavy,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: kSelectedBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.arrow_forward, color: kBlue, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: kBlue,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.bold = false});

  final IconData icon;
  final String text;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: kGrey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              fontSize: 13,
              height: 1.5,
              color: bold ? kNavy : kGrey,
            ),
          ),
        ),
      ],
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({
    required this.char,
    required this.active,
    required this.hasError,
  });

  final String char;
  final bool active;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final border = hasError
        ? const Color(0xFFD64545)
        : (active ? kBlue : kBorder);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 56,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: active ? 1.5 : 1),
      ),
      child: Text(
        char,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w800,
          fontSize: 24,
          color: kNavy,
        ),
      ),
    );
  }
}


/// بيحوّل الأرقام العربي (٠-٩) والفارسي (۰-۹) لإنجليزي أثناء الكتابة.
class _LatinDigitsFormatter extends TextInputFormatter {
  static const _arabic = '٠١٢٣٤٥٦٧٨٩';
  static const _persian = '۰۱۲۳۴۵۶۷۸۹';

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final buffer = StringBuffer();
    for (final ch in newValue.text.split('')) {
      final a = _arabic.indexOf(ch);
      final p = _persian.indexOf(ch);
      buffer.write(a != -1 ? a : (p != -1 ? p : ch));
    }
    return newValue.copyWith(text: buffer.toString());
  }
}