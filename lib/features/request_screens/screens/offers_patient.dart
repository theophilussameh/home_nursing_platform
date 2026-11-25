import 'package:flutter/material.dart';

import '../../../core/colors/colors.dart';
import '../../patient_screens/models/patient_model.dart';
import '../../patient_screens/shared_widgets/patient_bottom_bar.dart';
import '../models/request_model.dart';
import '../../offer_screens/models/offer_model.dart';
import '../../offer_screens/repositories/offer_repository.dart';


class OffersScreen extends StatefulWidget {
  const OffersScreen({super.key, required this.patient, required this.request});

  final Patient patient;
  final PatientRequest request;

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  static const _months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  // DateTime.weekday: 1 = الاثنين ... 7 = الأحد
  static const _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  final _offerRepo = OfferRepository();

  List<Offer> _offers = [];
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ───────────── البيانات ─────────────

  /// silent = true وقت السحب للتحديث (من غير دايرة تحميل بتغطي الصفحة).
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = false;
      });
    }

    try {
      final offers = await _offerRepo.getOffersForRequest(widget.request.id);
      if (!mounted) return;
      setState(() {
        _offers = offers;
        _loading = false;
        _error = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  // ───────────── Actions ─────────────

  void _acceptOffer(Offer offer) {
    // TODO: قبول العرض (محتاج دالة في OfferRepository تغيّر status لـ accepted)
  }

  void _rejectOffer(Offer offer) {
    // TODO: رفض العرض (محتاج دالة في OfferRepository تغيّر status لـ rejected)
  }

  // ───────────── نصوص ─────────────

  String _shortId(String id) => id.length > 6 ? id.substring(0, 6) : id;

  String _comparisonText(int n) {
    if (n == 0) return 'في انتظار العروض';
    if (n == 1) return 'عرض واحد';
    if (n == 2) return 'عرضين للمقارنة';
    return n <= 10 ? '$n عروض للمقارنة' : '$n عرض للمقارنة';
  }

  String _priceLabel(double price) {
    final text = price % 1 == 0 ? price.toInt().toString() : price.toStringAsFixed(2);
    return '$text ج.م';
  }

  /// مثال: اليوم، 5:00 م  /  بكرة، 9:30 ص  /  الخميس 8 أكتوبر، 5:00 م
  String _arrivalLabel(DateTime arrival) {
    final d = arrival.toLocal();
    final now = DateTime.now();

    // بنقارن بتواريخ UTC عشان فرق التوقيت الصيفي ما يبوّظش حساب الأيام.
    final diffDays = DateTime.utc(d.year, d.month, d.day)
        .difference(DateTime.utc(now.year, now.month, now.day))
        .inDays;

    final dayText = diffDays == 0
        ? 'اليوم'
        : diffDays == 1
        ? 'بكرة'
        : '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';

    final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final period = d.hour < 12 ? 'ص' : 'م';
    return '$dayText، $hour12:$minute $period';
  }

  // عدّليها حسب الحالات الفعلية في جدول offers عندك (pending هو الافتراضي).
  String _statusLabel(String status) {
    switch (status) {
      case 'accepted':
        return 'تم قبول العرض';
      case 'rejected':
        return 'تم رفض العرض';
      default:
        return status;
    }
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
              'العروض على طلبك',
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

  /// كارت ملخص الطلب اللي فوق.
  Widget _buildSummaryCard() {
    final r = widget.request;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD3E3F8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'طلب #${_shortId(r.id)} · ${r.cityAndDistrict}',
            style: const TextStyle(fontSize: 11.5, color: kGrey),
          ),
          const SizedBox(height: 10),
          Text(
            _comparisonText(_offers.length),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: kBlue,
            ),
          ),
        ],
      ),
    );
  }

  /// رسالة "لسه مفيش عروض" لما مفيش عروض وصلت على الطلب.
  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 56, 8, 24),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: kSelectedBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.hourglass_empty_rounded,
              color: kBlue,
              size: 34,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'لسه مفيش عروض',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'أول ما يوصلك عرض هتلاقيه هنا.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: kGrey, height: 1.7),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBox() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_outlined, size: 20, color: kBlue),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'السعر لا يشمل رسوم المنصة. بعد قبول العرض وتأكيد الممرض، تقدري تشاركي عنوانك بالتفصيل.',
              style: TextStyle(fontSize: 12.5, color: kGrey, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 80, 24, 24),
      children: [
        const Text(
          'حصل خطأ أثناء تحميل العروض',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: kGrey, height: 1.7),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: _load,
            child: const Text(
              'إعادة المحاولة',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: kBlue,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: kBlue));
    }
    if (_error) return _buildError();

    return RefreshIndicator(
      color: kBlue,
      onRefresh: () => _load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          _buildSummaryCard(),
          const SizedBox(height: 16),
          if (_offers.isEmpty)
            _buildEmptyState()
          else ...[
            for (final offer in _offers) ...[
              _OfferCard(
                nurseName: offer.nurse?.fullName ?? 'ممرض',
                nurseSubtitle: offer.nurse == null
                    ? 'ممرض مرخّص'
                    : 'ممرض مرخّص · ${offer.nurse!.city}',
                priceText: _priceLabel(offer.price),
                arrivalText: _arrivalLabel(offer.arrivalTime),
                // الأزرار بتظهر بس للعروض اللي لسه متعلّقة (pending).
                statusText: offer.status == 'pending'
                    ? null
                    : _statusLabel(offer.status),
                onAccept: () => _acceptOffer(offer),
                onReject: () => _rejectOffer(offer),
              ),
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 2),
            _buildInfoBox(),
          ],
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
                const SizedBox(height: 4),
                Expanded(child: _buildContent()),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: PatientBottomBar(
        currentIndex: 1,
        patient: widget.patient,
      ),
    );
  }
}

/// كارت عرض واحد من ممرض.
class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.nurseName,
    required this.nurseSubtitle,
    required this.priceText,
    required this.arrivalText,
    required this.statusText,
    required this.onAccept,
    required this.onReject,
  });

  final String nurseName;
  final String nurseSubtitle;
  final String priceText;
  final String arrivalText;

  /// لو مش null بنعرضه بدل أزرار القبول والرفض.
  final String? statusText;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  Widget _buildAvatar() {
    return Container(
      width: 52,
      height: 52,
      decoration: const BoxDecoration(
        color: kSelectedBg,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.person, color: kBlue, size: 28),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: kGrey)),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: kBlue,
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    if (statusText != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: kSelectedBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          statusText!,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: kBlue,
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: onAccept,
              style: ElevatedButton.styleFrom(
                backgroundColor: kBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'قبول العرض',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: onReject,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFDECEC),
                foregroundColor: const Color(0xFFD64545),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'رفض',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildAvatar(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nurseName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: kNavy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      nurseSubtitle,
                      style: const TextStyle(fontSize: 12, color: kGrey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _infoRow('سعر الخدمة', priceText),
          const SizedBox(height: 8),
          _infoRow('موعد الوصول', arrivalText),
          const SizedBox(height: 14),
          _buildActions(),
        ],
      ),
    );
  }
}