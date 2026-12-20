import 'package:flutter/material.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/offer_screens/models/offer_model.dart';
import 'package:home_nursing_platform/features/offer_screens/repositories/offer_repository.dart';
import 'package:home_nursing_platform/features/offer_screens/screens/acceptedOfferDetails_nurse.dart';
import 'package:home_nursing_platform/features/request_screens/repositories/request_repository.dart';

class AcceptedOffersScreen extends StatefulWidget {
  const AcceptedOffersScreen({
    super.key,
    required this.nurseId,
    this.loadOffers,
    this.onOpenDetails,
    this.onVerifyOtp,
  });

  final String nurseId;

  /// لو متمررة بتتنفذ بدل التحميل من الداتا بيز.
  final Future<List<AcceptedOfferItem>> Function(String nurseId)? loadOffers;

  /// لو متمررة بتتنفذ عند الضغط على زرار تفاصيل الزيارة.
  final ValueChanged<AcceptedOfferItem>? onOpenDetails;

  /// لو متمررة بتتنفذ بدل تأكيد الوصول بالكود في الداتا بيز.
  final Future<bool> Function(AcceptedOfferItem item, String otp)? onVerifyOtp;

  @override
  State<AcceptedOffersScreen> createState() => _AcceptedOffersScreenState();
}

class _AcceptedOffersScreenState extends State<AcceptedOffersScreen> {
  static const _font = 'Cairo';

  final _offerRepo = OfferRepository();
  final _requestRepo = RequestRepository();

  bool _loading = true;
  bool _failed = false;
  List<AcceptedOfferItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ───────────── البيانات ─────────────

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
          ? await _offerRepo.getAcceptedOffersForNurse(widget.nurseId)
          : await loader(widget.nurseId);
      if (!mounted) return;
      setState(() {
        _items = List.of(result);
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      if (silent) {
        _toast('تعذّر تحديث العروض');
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

  // ───────────── Actions ─────────────

  Future<bool> _verify(AcceptedOfferItem item, String otp) async {
    final custom = widget.onVerifyOtp;
    if (custom != null) return custom(item, otp);
    // بترمي BusinessException لو الكود غلط أو المحاولات خلصت.
    await _requestRepo.markNurseArrived(
      requestId: item.request.id,
      enteredCode: otp,
    );
    return true;
  }

  Future<AcceptedOfferItem?> _reloadItem(AcceptedOfferItem item) async {
    final list = await _offerRepo.getAcceptedOffersForNurse(widget.nurseId);
    for (final i in list) {
      if (i.offer.id == item.offer.id) return i;
    }
    return null;
  }

  Future<void> _openDetails(AcceptedOfferItem item) async {
    if (widget.onOpenDetails != null) {
      widget.onOpenDetails!(item);
      return;
    }
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AcceptedOfferVisitDetailsScreen(
          item: item,
          onVerify: (otp) => _verify(item, otp),
          loadItem: () => _reloadItem(item),
        ),
      ),
    );
    if (!mounted) return;
    // بعد تأكيد الوصول الطلب بيبقى arrived وبيختفي من القايمة.
    _load(silent: confirmed != true);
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
                  'عروضك المقبولة',
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    color: kNavy,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'المرضى اللي قبلوا عروضك وبانتظار الزيارة',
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
        text: 'حصلت مشكلة وإحنا بنحمّل عروضك',
        actionLabel: 'حاول تاني',
        onAction: () => _load(),
      );
    }
    if (_items.isEmpty) {
      return const _Message(text: 'مفيش عروض مقبولة دلوقتي');
    }
    return RefreshIndicator(
      color: kBlue,
      onRefresh: () => _load(silent: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, i) {
          final item = _items[i];
          return _AcceptedOfferCard(
            item: item,
            onOpenDetails: () => _openDetails(item),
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
            'متابعة عروضي',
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

class _AcceptedOfferCard extends StatelessWidget {
  const _AcceptedOfferCard({required this.item, required this.onOpenDetails});

  final AcceptedOfferItem item;
  final VoidCallback onOpenDetails;

  static const _font = 'Cairo';

  @override
  Widget build(BuildContext context) {
    final offer = item.offer;
    final request = item.request;

    final title = request.title;
    final address = request.detailedAddress ?? request.cityAndDistrict;
    final patientName = item.patientName ?? 'مريض';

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
          // ── المريض + حالة العرض ──
          Row(
            children: [
              _Avatar(url: item.patientImageUrl),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$patientName • مريض',
                  style: const TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: kNavy,
                  ),
                ),
              ),
              const _Chip(
                text: 'تم القبول',
                bg: Color(0xFFE6F6EC),
                fg: Color(0xFF1B8A4B),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── عنوان الطلب ──
          Text(
            title,
            style: const TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 17,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 12),

          // ── عنوان المريض ──
          _InfoRow(icon: Icons.location_on_outlined, text: address),
          const SizedBox(height: 8),

          // ── مدة الوصول ──
          _InfoRow(
            icon: Icons.schedule_outlined,
            text: 'مدة الوصول: ${arabicNumber(offer.arrivalMinutes)} دقيقة',
          ),
          const SizedBox(height: 8),

          // ── التكلفة ──
          _InfoRow(
            icon: Icons.credit_card_outlined,
            text: 'التكلفة: ${arabicNumber(offer.price)} ج.م',
            bold: true,
          ),
          const SizedBox(height: 16),

          // ── زرار التفاصيل وتأكيد الوصول ──
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: onOpenDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: kBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'تفاصيل الزيارة وتأكيد الوصول',
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ),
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
