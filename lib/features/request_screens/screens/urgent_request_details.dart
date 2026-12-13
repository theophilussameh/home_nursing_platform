import 'package:flutter/material.dart';
import 'package:home_nursing_platform/features/request_screens/screens/arabic_formatters%20.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/colors/colors.dart';
import '../../offer_screens/exceptions/business_exception.dart';
import '../../patient_screens/models/patient_model.dart';
import '../../patient_screens/models/visit_address_model.dart';
import '../../patient_screens/screens/visit_address.dart';
import '../../patient_screens/shared_widgets/patient_bottom_bar.dart';
import '../models/request_model.dart';
import '../repositories/request_repository.dart';
import 'dart:async';
class DirectRequestDetailsScreen extends StatefulWidget {
  const DirectRequestDetailsScreen({
    super.key,
    required this.patient,
    required this.request,
  });

  final Patient patient;
  final PatientRequest request;

  @override
  State<DirectRequestDetailsScreen> createState() =>
      _DirectRequestDetailsScreenState();
}

class _DirectRequestDetailsScreenState
    extends State<DirectRequestDetailsScreen> {
  final _repo = RequestRepository();

  late PatientRequest _request = widget.request;
  String? _arrivalCode;
  bool _loading = true;
  bool _savingAddress = false;
  Timer? _poll;
  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_request.status == RequestStatus.pendingNurse ||
          _request.status == RequestStatus.inProgress) {
        _load(silent: true);
      }
    });
  }
  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
  // ───────────── Data ─────────────

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);

    try {
      final data = await Supabase.instance.client
          .from('requests')
          .select('*, nurses(id, full_name, phone_number, city, district)')
          .eq('id', widget.request.id)
          .single();
      _request = PatientRequest.fromJson(data);
    } catch (e) {
      debugPrint('DirectRequest load failed: $e');
    }

    if (_request.status == RequestStatus.inProgress ||
        _request.status == RequestStatus.arrived) {
      try {
        final code = await _repo.getArrivalCode(_request.id);
        if (code != null) _arrivalCode = code;
        debugPrint('arrival code = $code | status = ${_request.status}');
      } catch (e) {
        debugPrint('getArrivalCode failed: $e');
      }
    } else {
      _arrivalCode = null;
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _editAddress() async {
    if (_savingAddress || !_request.canAddDetailedAddress) return;

    final nurseName = (_request.nurse?.fullName ?? '').isEmpty
        ? 'الممرض'
        : _request.nurse!.fullName;

    final address = await Navigator.push<VisitAddress>(
      context,
      MaterialPageRoute(
        builder: (_) => VisitAddressScreen(
          request: _request,
          nurseName: nurseName,
          currentAddress: _request.detailedAddress,
        ),
      ),
    );
    if (address == null || !mounted) return;

    setState(() => _savingAddress = true);
    try {
      final updated = await _repo.addDetailedAddress(
        requestId: _request.id,
        detailedAddress: address.asText,
      );
      if (!mounted) return;
      setState(() => _request = PatientRequest(
        id: updated.id,
        patientId: updated.patientId,
        title: updated.title,
        description: updated.description,
        cityAndDistrict: updated.cityAndDistrict,
        status: updated.status,
        createdAt: updated.createdAt,
        suggestedPrice: updated.suggestedPrice,
        scheduledAt: updated.scheduledAt,
        detailedAddress: updated.detailedAddress,
        nurseId: updated.nurseId,
        serviceId: updated.serviceId,
        nurse: _request.nurse, // addDetailedAddress مبترجعش بيانات الممرض
      ));
      _showMessage('تم حفظ العنوان التفصيلي');
    } on BusinessException catch (e) {
      _showMessage(e.message);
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

  String _shortId(String id) => id.length > 6 ? id.substring(0, 6) : id;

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
              'تفاصيل الطلب',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: kNavy,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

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
          if (r.scheduledAt != null)
            _summaryLine(
              Icons.schedule_rounded,
              'الموعد المطلوب: ${formatDayAndTime(r.scheduledAt!)}',
            ),
          if (r.suggestedPrice != null)
            _summaryLine(
              Icons.payments_outlined,
              'سعر الخدمة: ${formatPrice(r.suggestedPrice!)}',
            ),
        ],
      ),
    );
  }

  /// كارت الممرض + حالة الطلب.
  Widget _buildNurseCard() {
    final nurse = _request.nurse;
    final name = (nurse?.fullName ?? '').isEmpty ? 'الممرض' : nurse!.fullName;
    final subtitle = (nurse?.city ?? '').isEmpty
        ? 'ممرض مرخّص'
        : 'ممرض مرخّص · ${nurse!.city}';

    final (String status, Color bg, Color fg) = switch (_request.status) {
      RequestStatus.pendingNurse => (
      'في انتظار موافقة الممرض',
      kSelectedBg,
      kBlue,
      ),
      RequestStatus.inProgress => (
      'الممرض قبل طلبك',
      const Color(0xFFE6F6EC),
      const Color(0xFF1E8E4E),
      ),
      RequestStatus.arrived => (
      'الممرض وصل',
      const Color(0xFFE6F6EC),
      const Color(0xFF1E8E4E),
      ),
      RequestStatus.completed => (
      'تمت الزيارة',
      const Color(0xFFE6F6EC),
      const Color(0xFF1E8E4E),
      ),
      RequestStatus.cancelled => (
      'الطلب اتلغى أو الممرض رفضه',
      const Color(0xFFFDECEC),
      const Color(0xFFD64545),
      ),
      _ => ('قيد المعالجة', kSelectedBg, kBlue),
    };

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
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: kSelectedBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person, color: kBlue, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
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
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: kGrey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              status,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArrivalCodeCard(String code) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD3E3F8)),
      ),
      child: Column(
        children: [
          const Text(
            'كود الوصول',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            code,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
              color: kBlue,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'قولي للممرض الكود لما يوصل عندك.',
            style: TextStyle(fontSize: 12, color: kGrey),
          ),
        ],
      ),
    );
  }

  /// كارت العنوان: ظاهر من أول لحظة، ومقفول لحد ما الممرض يوافق.
  Widget _buildAddressCard() {
    final enabled = _request.canAddDetailedAddress;
    final address = _request.detailedAddress;
    final hasAddress = address != null && address.isNotEmpty;

    return Opacity(
      opacity: enabled || hasAddress ? 1 : 0.55,
      child: Container(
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
            Row(
              children: [
                Icon(
                  enabled ? Icons.location_on_outlined : Icons.lock_outline,
                  size: 20,
                  color: kBlue,
                ),
                const SizedBox(width: 8),
                const Text(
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
              hasAddress
                  ? address
                  : enabled
                  ? 'الممرض قبل طلبك. أضيفي عنوانك بالتفصيل علشان يوصلك.'
                  : 'هتقدر تضيف العنوان بعد ما الممرض يوافق على طلبك.',
              style: TextStyle(
                fontSize: 12.5,
                color: hasAddress ? kNavy : kGrey,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: (!enabled || _savingAddress) ? null : _editAddress,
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
                  hasAddress ? 'تعديل العنوان' : 'إضافة العنوان التفصيلي',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: kBlue));
    }

    final code = _arrivalCode;
    final cancelled = _request.status == RequestStatus.cancelled;

    return RefreshIndicator(
      color: kBlue,
      onRefresh: () => _load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          _buildSummaryCard(),
          const SizedBox(height: 16),
          _buildNurseCard(),
          const SizedBox(height: 16),
          if (code != null &&
              (_request.status == RequestStatus.inProgress ||
                  _request.status == RequestStatus.arrived)) ...[
            _buildArrivalCodeCard(code),
            const SizedBox(height: 16),
          ],
          if (!cancelled) _buildAddressCard(),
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