import 'package:flutter/material.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/nurse_services/models/offers_onservices_model.dart';
import 'package:home_nursing_platform/features/nurse_services/repository/services_repository.dart';
import 'package:home_nursing_platform/features/nurse_services/visit_details_screen.dart';
import 'package:home_nursing_platform/features/offer_screens/exceptions/business_exception.dart';
import 'package:home_nursing_platform/features/request_screens/models/request_model.dart'
    show DirectRequestAction;
import 'package:home_nursing_platform/features/request_screens/repositories/request_repository.dart';

/// شاشة الحجوزات المباشرة الواردة للممرض (طلبات زيارة لخدماته).
///
/// • التحميل: [NurseServiceRepository.getIncomingServiceOffers]
///   (الجديدة + اللي الممرض قبلها وفي انتظار تأكيد الوصول).
/// • "رفض": [RequestRepository.respondToDirectRequest] (reject) → الطلب بيتلغي.
/// • "قبول وعرض التفاصيل": respondToDirectRequest (accept) وبعدها شاشة تفاصيل الزيارة.
/// • تأكيد الوصول بالكود: [RequestRepository.markNurseArrived] من شاشة التفاصيل.
///
/// الـ callbacks الاختيارية ([loadOffers] و[onStartVisit] و[onVerifyOtp]
/// و[onRejectOffer]) لو اتمررت بتتنفذ بدل التنفيذ الافتراضي (مفيدة للتجارب).
class ServiceOffersScreen extends StatefulWidget {
  const ServiceOffersScreen({
    super.key,
    required this.nurseId,
    this.loadOffers,
    this.onStartVisit,
    this.onVerifyOtp,
    this.onRejectOffer,
  });

  final String nurseId;

  /// لو متمررة بتتنفذ بدل التحميل من الداتا بيز.
  final Future<List<ServiceOffer>> Function(String nurseId)? loadOffers;

  /// لو متمررة بتتنفذ بدل (القبول + فتح شاشة تفاصيل الزيارة).
  final ValueChanged<ServiceOffer>? onStartVisit;

  /// لو متمررة بتتنفذ بدل تأكيد الوصول بالكود في الداتا بيز.
  final Future<bool> Function(ServiceOffer offer, String otp)? onVerifyOtp;

  /// لو متمررة بتتنفذ بدل رفض الطلب في الداتا بيز. لو رمت exception
  /// الطلب بيفضل في القايمة.
  final Future<void> Function(ServiceOffer offer)? onRejectOffer;

  @override
  State<ServiceOffersScreen> createState() => _ServiceOffersScreenState();
}

class _ServiceOffersScreenState extends State<ServiceOffersScreen> {
  static const _font = 'Cairo';
  static const _rejectColor = Color(0xFFD64545);

  final _serviceRepo = NurseServiceRepository();
  final _requestRepo = RequestRepository();

  bool _loading = true;
  bool _failed = false;
  List<ServiceOffer> _offers = [];

  /// الطلبات اللي بيتنفذ عليها قبول/رفض دلوقتي (عشان نقفل أزرارها).
  final Map<String, DirectRequestAction> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ───────────── البيانات ─────────────

  /// silent = true وقت السحب للتحديث أو بعد الرجوع من شاشة التفاصيل
  /// (من غير دايرة تحميل بتغطي الصفحة).
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }

    try {
      final loader = widget.loadOffers;
      final result = loader == null
          ? await _serviceRepo.getIncomingServiceOffers()
          : await loader(widget.nurseId);
      if (!mounted) return;
      setState(() {
        _offers = List.of(result);
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      if (silent) {
        // بنسيب القايمة اللي معروضة زي ما هي ونبلّغ بس.
        _toast('تعذّر تحديث الطلبات');
      } else {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontFamily: _font)),
      ),
    );
  }

  /// بيشيل الطلب من حالة "بيتنفذ" وبيعرض الرسالة.
  void _failBusy(String offerId, String message) {
    if (!mounted) return;
    setState(() => _busy.remove(offerId));
    _toast(message);
  }

  // ───────────── Actions ─────────────

  /// قبول -> (لو لسه ما اتقبلش) نقبله في الداتا بيز -> شاشة تفاصيل الزيارة.
  /// الطلب اللي اتقبل قبل كده بيفتح شاشة التفاصيل على طول.
  /// لو الزيارة اتأكدت (الكود صح) بنقفل الشاشة دي ونرجع للهوم.
  Future<void> _accept(ServiceOffer offer) async {
    if (widget.onStartVisit != null) return widget.onStartVisit!(offer);
    if (_busy.containsKey(offer.id)) return;

    if (!offer.isAccepted) {
      setState(() => _busy[offer.id] = DirectRequestAction.accept);
      try {
        await _requestRepo.respondToDirectRequest(
          requestId: offer.id,
          action: DirectRequestAction.accept,
        );
      } on BusinessException catch (e) {
        return _failBusy(offer.id, e.message);
      } catch (_) {
        return _failBusy(offer.id, 'معرفناش نقبل الطلب. جرّب تاني.');
      }
      if (!mounted) return;
      setState(() => _busy.remove(offer.id));
    }

    final verify = widget.onVerifyOtp;
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitDetailsScreen(
          offer: offer,
          loadOffer: () => _findOffer(offer.id),
          onVerify: (otp) =>
              verify != null ? verify(offer, otp) : _confirmArrival(offer, otp),
        ),
      ),
    );
    if (!mounted) return;

    if (confirmed == true) {
      Navigator.of(context).pop(true);
    } else {
      // الطلب ممكن يكون اتقبل: نحدّث القايمة عشان الكارت يظهر "تم القبول".
      _load(silent: true);
    }
  }

  /// أحدث نسخة من الطلب (فيها العنوان التفصيلي لو المريض ضافه).
  Future<ServiceOffer?> _findOffer(String id) async {
    final loader = widget.loadOffers;
    final offers = loader == null
        ? await _serviceRepo.getIncomingServiceOffers()
        : await loader(widget.nurseId);
    for (final o in offers) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// تأكيد الوصول بالكود. لو الكود غلط أو المحاولات خلصت،
  /// markNurseArrived بترمي BusinessException ورسالتها بتظهر في شاشة التفاصيل.
  Future<bool> _confirmArrival(ServiceOffer offer, String otp) async {
    await _requestRepo.markNurseArrived(requestId: offer.id, enteredCode: otp);
    return true;
  }

  /// رفض -> تأكيد، بعدين الطلب يتلغي ويتشال من القايمة.
  Future<void> _reject(ServiceOffer offer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'رفض الطلب',
            style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'الطلب هيتلغي وهيظهر للمريض إنك رفضته، وهيتشال من الصفحة دي.',
            style: TextStyle(fontFamily: _font, fontSize: 13, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'إلغاء',
                style: TextStyle(fontFamily: _font, color: kGrey),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'رفض',
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w800,
                  color: _rejectColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy[offer.id] = DirectRequestAction.reject);
    try {
      final custom = widget.onRejectOffer;
      if (custom != null) {
        await custom(offer);
      } else {
        await _requestRepo.respondToDirectRequest(
          requestId: offer.id,
          action: DirectRequestAction.reject,
        );
      }
      if (!mounted) return;
      setState(() {
        _offers.removeWhere((o) => o.id == offer.id);
        _busy.remove(offer.id);
      });
    } on BusinessException catch (e) {
      _failBusy(offer.id, e.message);
    } catch (_) {
      _failBusy(offer.id, 'معرفناش نرفض الطلب. جرّب تاني.');
    }
  }

  // ───────────── UI ─────────────

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TopBar(onBack: () => Navigator.of(context).maybePop()),
                const SizedBox(height: 16),
                const Text(
                  'طلبات قريبة منك',
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    color: kNavy,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'اقبل الطلب اللي يناسبك أو ارفضه',
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 12,
                    color: kGrey,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: kBlue));
    }
    if (_failed) {
      return _Message(
        text: 'حصلت مشكلة وإحنا بنحمّل الطلبات',
        actionLabel: 'حاول تاني',
        onAction: _load,
      );
    }
    if (_offers.isEmpty) {
      return const _Message(text: 'مفيش طلبات دلوقتي');
    }
    return RefreshIndicator(
      color: kBlue,
      onRefresh: () => _load(silent: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: _offers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, i) {
          final offer = _offers[i];
          return _OfferCard(
            offer: offer,
            busyAction: _busy[offer.id],
            onAccept: () => _accept(offer),
            onReject: () => _reject(offer),
          );
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: kGrey,
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w700,
                  color: kBlue,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Text(
            'العروض',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: kNavy,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onBack,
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

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.onAccept,
    required this.onReject,
    this.busyAction,
  });

  final ServiceOffer offer;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  /// الإجراء اللي بيتنفذ على الطلب ده دلوقتي (الأزرار مقفولة، والزرار
  /// المعني بيعرض دايرة تحميل).
  final DirectRequestAction? busyAction;

  static const _font = 'Cairo';

  bool get _busy => busyAction != null;

  Widget _spinner() => const SizedBox(
    width: 18,
    height: 18,
    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
  );

  ButtonStyle _style(Color bg, Color disabledBg) => ElevatedButton.styleFrom(
    backgroundColor: bg,
    foregroundColor: Colors.white,
    disabledBackgroundColor: disabledBg,
    disabledForegroundColor: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );

  Widget _buildActions() {
    // اللي الممرض قبله: زرار واحد يفتح التفاصيل ويأكد الوصول.
    if (offer.isAccepted) {
      return SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
          onPressed: _busy ? null : onAccept,
          style: _style(kBlue, const Color(0xFFB8CDF0)),
          child: const Text(
            'تفاصيل الزيارة وتأكيد الوصول',
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _busy ? null : onReject,
              style: _style(const Color(0xFFD64545), const Color(0xFFEBB4B4)),
              child: busyAction == DirectRequestAction.reject
                  ? _spinner()
                  : const Text(
                      'رفض',
                      style: TextStyle(
                        fontFamily: _font,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 5,
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _busy ? null : onAccept,
              style: _style(kBlue, const Color(0xFFB8CDF0)),
              child: busyAction == DirectRequestAction.accept
                  ? _spinner()
                  : const Text(
                      'قبول وعرض التفاصيل',
                      style: TextStyle(
                        fontFamily: _font,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── المريض + الشيبس ──
          Row(
            children: [
              _Avatar(url: offer.patientImageUrl),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${offer.patientName} • مريض',
                  style: const TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: kNavy,
                  ),
                ),
              ),
              if (offer.isAccepted)
                const _Chip(
                  text: 'تم القبول',
                  bg: Color(0xFFE6F6EC),
                  fg: Color(0xFF1B8A4B),
                )
              else if (offer.isNew)
                const _Chip(text: 'طلب جديد', bg: kSelectedBg, fg: kBlue),
            ],
          ),
          const SizedBox(height: 14),

          // ── اسم الخدمة ──
          Text(
            'طلب زيارة: ${offer.serviceName}',
            style: const TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 17,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 12),

          // ── العنوان المختصر ──
          _InfoRow(icon: Icons.location_on_outlined, text: offer.address),
          const SizedBox(height: 8),

          // ── التكلفة ──
          _InfoRow(
            icon: Icons.credit_card_outlined,
            text: 'التكلفة: ${arabicNumber(offer.price)} ج.م',
            bold: true,
          ),
          const SizedBox(height: 16),

          _buildActions(),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.bg, required this.fg});

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w700,
          fontSize: 11,
          color: fg,
        ),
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
      children: [
        Icon(icon, size: 18, color: kGrey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              fontSize: 12,
              color: bold ? kNavy : kGrey,
            ),
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    const size = 44.0;
    final fallback = Container(
      width: size,
      height: size,
      color: kSelectedBg,
      child: const Icon(Icons.person, color: kBlue),
    );

    return ClipOval(
      child: url == null
          ? fallback
          : Image.network(
              url!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback,
            ),
    );
  }
}
