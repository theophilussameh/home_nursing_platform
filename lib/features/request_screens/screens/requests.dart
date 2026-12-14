import 'package:flutter/material.dart';
import 'package:home_nursing_platform/features/request_screens/screens/arabic_formatters%20.dart';

import '../../../core/colors/colors.dart';
import '../../offer_screens/repositories/offer_repository.dart';
import '../models/request_model.dart';
import '../repositories/request_repository.dart';
import '../../patient_screens/models/patient_model.dart';
import '../../patient_screens/shared_widgets/custom_widget.dart';
import '../../patient_screens/shared_widgets/patient_bottom_bar.dart';
import 'make_post.dart';
import 'offers_patient.dart';
import 'urgent_request_details.dart';
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key, required this.patient});

  final Patient patient;

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestItem {
  const _RequestItem(this.request, this.offersCount);

  final PatientRequest request;
  final int offersCount;
}

class _RequestsScreenState extends State<RequestsScreen> {
  final _requestRepo = RequestRepository();
  final _offerRepo = OfferRepository();

  List<_RequestItem> _items = [];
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
      final requests = await _requestRepo.getPatientRequests(widget.patient.id);
      final counts = await Future.wait(requests.map(_offersCount));

      if (!mounted) return;
      setState(() {
        _items = [
          for (var i = 0; i < requests.length; i++)
            _RequestItem(requests[i], counts[i]),
        ];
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

  /// عدد العروض اللي وصلت على الطلب (لو حصل خطأ بنعتبره صفر).
  Future<int> _offersCount(PatientRequest request) async {
    if (request.isDirectBooking) return 0;
    try {
      final offers = await _offerRepo.getOffersForRequest(request.id);
      return offers.length;
    } catch (_) {
      return 0;
    }
  }

  // ───────────── نصوص ─────────────

  String _shortId(String id) => id.length > 6 ? id.substring(0, 6) : id;

  /// switch على الـ enum من غير default: Dart هيحذّرك لو ضفتي حالة جديدة ونسيتيها.
  String _statusLabel(RequestStatus status) => switch (status) {
    RequestStatus.pendingNurse => 'في انتظار رد الممرض',
    RequestStatus.open => 'مفتوح',
    RequestStatus.inProgress => 'تم قبول عرض',
    RequestStatus.arrived => 'الممرض وصل',
    RequestStatus.completed => 'مكتمل',

    RequestStatus.cancelled => 'ملغي',
  };

  String _chipText(_RequestItem item) {
    final r = item.request;
    if (r.isDirectBooking) return _statusLabel(r.status);
    if (r.status == RequestStatus.open) {
      return item.offersCount > 0 ? 'وصلت عروض' : 'في انتظار العروض';
    }
    return _statusLabel(r.status);
  }

  String _subtitle(PatientRequest r) {
    return [
      'طلب #${_shortId(r.id)}',
      if (r.scheduledAt != null) formatDayAndTime(r.scheduledAt!),
      if (r.suggestedPrice != null) formatPrice(r.suggestedPrice!),
    ].join(' · ');
  }

  String _offersLine(int n) {
    if (n == 0) return 'لا يوجد عروض بعد ';
    final what = n == 1
        ? 'عرض واحد وصل ليكي'
        : n == 2
        ? 'عرضين وصلوا ليكي'
        : n <= 10
        ? '$n عروض وصلوا ليكي'
        : '$n عرض وصلوا ليكي';
    return '$what · راجعي العروض';
  }
  String _cardLine(_RequestItem item) {
    final r = item.request;
    if (r.isDirectBooking) {
      return switch (r.status) {
        RequestStatus.pendingNurse => 'في انتظار موافقة الممرض',
        RequestStatus.inProgress => 'الممرض قبل · أضيفي عنوانك',
        _ => _statusLabel(r.status),
      };
    }
    return _offersLine(item.offersCount);
  }

  // ───────────── Actions ─────────────

  void _addRequest() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MakePostScreen(patient: widget.patient),
      ),
    );
  }

  void _openRequest(_RequestItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => item.request.isDirectBooking
            ? DirectRequestDetailsScreen(
          patient: widget.patient,
          request: item.request,
        )
            : OffersScreen(patient: widget.patient, request: item.request),
      ),
    );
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
              'طلباتي',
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

  Widget _buildMessage(
    String text, {
    String? actionText,
    VoidCallback? onAction,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 80, 24, 24),
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: kGrey, height: 1.7),
        ),
        if (actionText != null) ...[
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: onAction,
              child: Text(
                actionText,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: kBlue,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: kBlue));
    }

    if (_error) {
      return _buildMessage(
        'حصل خطأ أثناء تحميل طلباتك',
        actionText: 'إعادة المحاولة',
        onAction: _load,
      );
    }

    return RefreshIndicator(
      color: kBlue,
      onRefresh: () => _load(silent: true),
      child: _items.isEmpty
          ? _buildMessage(
              'لسه مفيش طلبات.\nاضغطي على "اضافة طلب جديد" علشان تبدأي.',
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final item = _items[i];
                return _RequestCard(
                  title: item.request.title,
                  chipText: _chipText(item),
                  subtitle: _subtitle(item.request),
                  offersLine: _cardLine(item),
                  hasOffers:
                  item.offersCount > 0 || item.request.isDirectBooking,
                  onTap: () => _openRequest(item),
                );
              },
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
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: PrimaryButton(
                    text: 'اضافة طلب جديد',
                    onPressed: _addRequest,
                  ),
                ),
                const SizedBox(height: 16),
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

/// كارت طلب واحد (زي التصميم): العنوان + الحالة + رقم الطلب + سطر العروض.
class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.title,
    required this.chipText,
    required this.subtitle,
    required this.offersLine,
    required this.hasOffers,
    required this.onTap,
  });

  final String title;
  final String chipText;
  final String subtitle;
  final String offersLine;
  final bool hasOffers;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: kBlue),
    );

    return Material(
      color: kSelectedBg,
      shape: shape,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: kNavy,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          chipText,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: hasOffers ? kBlue : kGrey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11.5, color: kGrey),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      offersLine,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: hasOffers ? kBlue : kGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_left, color: kGrey, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
