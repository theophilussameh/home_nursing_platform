import 'package:flutter/material.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/nurse_services/models/offers_onservices_model.dart';
import 'package:home_nursing_platform/features/nurse_services/visit_details_screen.dart';
///
/// بتجيب الطلبات الخاصة بالممرض [nurseId] عن طريق [loadOffers]
/// (اللي هيربطها زميلك بالـ repo / الداتا بيز)، وبتتعامل مع حالات
/// اللودينج والخطأ والقايمة الفاضية.
/// [onStartVisit] لو اتمرر بيتنفذ بدل فتح شاشة تفاصيل الزيارة.
/// [onVerifyOtp] بيتأكد من كود الـ OTP وبيتمرر لشاشة تفاصيل الزيارة.
/// كل كارت فيه "رفض" (بيشيل الطلب ويبلّغ المريض عن طريق [onRejectOffer])
/// و"قبول وعرض التفاصيل" (بيفتح شاشة تفاصيل الزيارة).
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

  /// بتجيب الطلبات من الباك إند. TODO: اربطها بالـ repo.
  final Future<List<ServiceOffer>> Function(String nurseId)? loadOffers;

  final ValueChanged<ServiceOffer>? onStartVisit;
  final Future<bool> Function(ServiceOffer offer, String otp)? onVerifyOtp;

  /// بيرفض الطلب في الباك إند وبيبعت رسالة للمريض إن الممرض رفض طلبه.
  /// لو رمى exception الطلب بيفضل في القايمة. TODO: اربطه بالـ repo.
  final Future<void> Function(ServiceOffer offer)? onRejectOffer;

  @override
  State<ServiceOffersScreen> createState() => _ServiceOffersScreenState();
}

class _ServiceOffersScreenState extends State<ServiceOffersScreen> {
  static const _font = 'Cairo';
  static const _rejectColor = Color(0xFFD64545);

  bool _loading = true;
  bool _failed = false;
  List<ServiceOffer> _offers = [];

  /// أرقام الطلبات اللي بيتم رفضها دلوقتي (عشان نقفل أزرارها).
  final Set<String> _rejecting = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final loader = widget.loadOffers;
      // TODO: لحد ما الـ repo يتربط، بنعرض قايمة فاضية.
      final result = loader == null
          ? <ServiceOffer>[]
          : await loader(widget.nurseId);
      if (!mounted) return;
      setState(() {
        _offers = List.of(result);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  /// قبول -> شاشة تفاصيل الزيارة.
  /// لو الزيارة اتأكدت (الـ OTP صح) بنقفل الشاشة دي ونرجع للهوم.
  Future<void> _accept(ServiceOffer offer) async {
    if (widget.onStartVisit != null) return widget.onStartVisit!(offer);
    final verify = widget.onVerifyOtp;
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitDetailsScreen(
          offer: offer,
          onVerify: verify == null ? null : (otp) => verify(offer, otp),
        ),
      ),
    );
    if (confirmed == true && mounted) Navigator.of(context).pop(true);
  }

  /// رفض -> تأكيد، بعدين الطلب يتشال ويتبعت للمريض إنه اترفض.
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
            'هيتبعت للمريض إنك رفضت طلبه، والطلب هيتشال من الصفحة دي.',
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

    setState(() => _rejecting.add(offer.id));
    try {
      // TODO: الـ repo يرفض الطلب ويبعت رسالة للمريض.
      await widget.onRejectOffer?.call(offer);
      if (!mounted) return;
      setState(() {
        _offers.removeWhere((o) => o.id == offer.id);
        _rejecting.remove(offer.id);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _rejecting.remove(offer.id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('معرفناش نرفض الطلب. جرّب تاني.')),
      );
    }
  }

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
                  style: TextStyle(fontFamily: _font, fontSize: 12, color: kGrey),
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
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: _offers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, i) {
          final offer = _offers[i];
          return _OfferCard(
            offer: offer,
            busy: _rejecting.contains(offer.id),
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
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: kGrey),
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
    this.busy = false,
  });

  final ServiceOffer offer;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  /// بيتم رفض الطلب دلوقتي: الأزرار مقفولة.
  final bool busy;

  static const _font = 'Cairo';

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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${offer.patientName} • مريض',
                      style: const TextStyle(
                        fontFamily: _font,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: kNavy,
                      ),
                    ),
                  ],
                ),
              ),
              if (offer.isNew)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: kSelectedBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'طلب جديد',
                    style: TextStyle(
                      fontFamily: _font,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                      color: kBlue,
                    ),
                  ),
                ),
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
          _InfoRow(
            icon: Icons.location_on_outlined,
            text: offer.address,
          ),
          const SizedBox(height: 8),

          // ── التكلفة ──
          _InfoRow(
            icon: Icons.credit_card_outlined,
            text: 'التكلفة: ${arabicNumber(offer.price)} ج.م',
            bold: true,
          ),
          const SizedBox(height: 16),

          // ── رفض / قبول ──
          Row(
            children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: busy ? null : onReject,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD64545),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFEBB4B4),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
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
                    onPressed: busy ? null : onAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kBlue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFB8CDF0),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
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
          ),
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