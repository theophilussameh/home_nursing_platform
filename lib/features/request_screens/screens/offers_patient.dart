import 'package:flutter/material.dart';
import 'package:home_nursing_platform/features/request_screens/screens/arabic_formatters%20.dart';

import '../../../core/colors/colors.dart';
import '../../patient_screens/models/patient_model.dart';
import '../../patient_screens/shared_widgets/patient_bottom_bar.dart';
import '../models/request_model.dart';
import '../../offer_screens/models/offer_model.dart';
import '../../offer_screens/repositories/offer_repository.dart';
import '../../offer_screens/exceptions/business_exception.dart';
import '../../patient_screens/shared_widgets/custom_widget.dart';
import '../repositories/request_repository.dart';

class OffersScreen extends StatefulWidget {
  const OffersScreen({super.key, required this.patient, required this.request});

  final Patient patient;
  final PatientRequest request;

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  final _offerRepo = OfferRepository();
  final _requestRepo = RequestRepository();

  /// نسخة محلية من الطلب، عشان تتحدّث بعد حفظ العنوان التفصيلي.
  late PatientRequest _request;

  List<Offer> _offers = [];
  bool _loading = true;
  bool _error = false;
  bool _savingAddress = false;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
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

  /// بتفتح شيت لكتابة العنوان التفصيلي وبتحفظه (إضافة أو تعديل).
  Future<void> _editAddress() async {
    if (_savingAddress) return;

    final address = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddressSheet(initial: _request.detailedAddress),
    );
    if (address == null || !mounted) return;

    setState(() => _savingAddress = true);
    try {
      final updated = await _requestRepo.addDetailedAddress(
        requestId: _request.id,
        detailedAddress: address,
      );
      if (!mounted) return;
      setState(() => _request = updated);
      _showMessage('تم حفظ العنوان التفصيلي');
    } on BusinessException {
      _showMessage(
        'مش هينفع نحفظ العنوان دلوقتي، تأكدي إن الطلب اتقبل له عرض.',
      );
    } catch (_) {
      _showMessage('حصل خطأ أثناء حفظ العنوان، حاولي تاني');
    } finally {
      if (mounted) setState(() => _savingAddress = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ───────────── نصوص ─────────────

  String _shortId(String id) => id.length > 6 ? id.substring(0, 6) : id;

  String _comparisonText(int n) {
    if (n == 0) return 'في انتظار العروض';
    if (n == 1) return 'عرض واحد';
    if (n == 2) return 'عرضين للمقارنة';
    return n <= 10 ? '$n عروض للمقارنة' : '$n عرض للمقارنة';
  }

  /// switch على الـ enum من غير default: Dart هيحذّرك لو ضفتي حالة جديدة ونسيتيها.
  String _statusLabel(OfferStatus status) => switch (status) {
    OfferStatus.pending => 'في انتظار الرد',
    OfferStatus.accepted => 'تم قبول العرض',
    OfferStatus.rejected => 'تم رفض العرض',
  };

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

  /// سطر صغير (أيقونة + نص) جوه كارت الملخص.
  Widget _summaryLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 15, color: kGrey),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, color: kGrey),
            ),
          ),
        ],
      ),
    );
  }

  /// كارت ملخص الطلب اللي فوق.
  Widget _buildSummaryCard() {
    final r = _request;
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
          // الموعد والسعر المقترح بيظهروا بس لو موجودين على الطلب.
          if (r.scheduledAt != null)
            _summaryLine(
              Icons.schedule_rounded,
              'الموعد المطلوب: ${formatDayAndTime(r.scheduledAt!)}',
            ),
          if (r.suggestedPrice != null)
            _summaryLine(
              Icons.payments_outlined,
              'السعر المقترح: ${formatPrice(r.suggestedPrice!)}',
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

  /// كارت العنوان التفصيلي: بيظهر بس بعد قبول عرض (in_progress).
  Widget _buildAddressCard() {
    final raw = _request.detailedAddress;
    final address = (raw == null || raw.isEmpty) ? null : raw;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.location_on_outlined, size: 20, color: kBlue),
              SizedBox(width: 8),
              Text(
                'العنوان التفصيلي',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            address ??
                'تم قبول عرض على طلبك. أضيفي عنوانك بالتفصيل (الشارع، رقم العمارة، الشقة) علشان الممرض يوصلك.',
            style: TextStyle(
              fontSize: 12.5,
              color: address == null ? kGrey : kNavy,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: _savingAddress ? null : _editAddress,
              style: ElevatedButton.styleFrom(
                backgroundColor: kBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _savingAddress
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      address == null
                          ? 'إضافة العنوان التفصيلي'
                          : 'تعديل العنوان',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
          if (_request.canAddDetailedAddress) ...[
            _buildAddressCard(),
            const SizedBox(height: 16),
          ],
          if (_offers.isEmpty)
            _buildEmptyState()
          else ...[
            for (final offer in _offers) ...[
              _OfferCard(
                nurseName: offer.nurse?.fullName ?? 'ممرض',
                nurseSubtitle: offer.nurse == null
                    ? 'ممرض مرخّص'
                    : 'ممرض مرخّص · ${offer.nurse!.city}',
                priceText: formatPrice(offer.price),
                arrivalText: formatDayAndTime(offer.arrivalTime),
                // الأزرار بتظهر بس للعروض اللي لسه متعلّقة (pending).
                statusText: offer.isPending ? null : _statusLabel(offer.status),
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

/// شيت كتابة العنوان التفصيلي. بيرجّع النص (بعد trim) أو null لو اتقفل.
class _AddressSheet extends StatefulWidget {
  const _AddressSheet({this.initial});

  final String? initial;

  @override
  State<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends State<_AddressSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    if (value == null || value.trim().isEmpty) return 'اكتبي العنوان التفصيلي';
    if (value.trim().length < 5) return 'اكتبي عنوان أوضح';
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // بيرفع الشيت فوق الكيبورد.
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'العنوان التفصيلي',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'هيظهر للممرض اللي اتقبل عرضه بس.',
                style: TextStyle(fontSize: 12.5, color: kGrey),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _controller,
                validator: _validate,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                minLines: 3,
                maxLines: 4,
                autofocus: true,
                style: const TextStyle(fontSize: 14, color: kNavy),
                decoration: appInputDecoration(
                  'مثال: شارع الجمهورية، عمارة 12، الدور 3، شقة 7',
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(text: 'حفظ العنوان', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
