import 'package:flutter/material.dart';

import '../../../core/colors/colors.dart';
import '../../patient_screens/models/patient_model.dart';
import '../../patient_screens/shared_widgets/custom_widget.dart';
import '../../nurse_services/models/services_model.dart';
import 'urgent_request.dart';
import '../../request_screens/screens/requests.dart';
import '../../request_screens/repositories/request_repository.dart';
import '../../offer_screens/exceptions/business_exception.dart';
import '../../patient_screens/shared_widgets/date_time_urgent_request.dart';
import '../../request_screens/repositories/request_repository.dart';
import '../../request_screens/screens/urgent_request_details.dart';
import '../../offer_screens/exceptions/business_exception.dart';
// ───────────── السعر النهائي (موقوف مؤقتاً لحد ما نتأكد منه) ─────────────
/*
/// مصاريف المواصلات.
/// TODO: تيجي من الداتا بيز / تتحسب حسب المنطقة.
const double _kTransportFee = 20;

/// رسوم المنصة.
/// TODO: تيجي من الإعدادات.
const double _kPlatformFee = 5;
*/

class RequestDetailsScreen extends StatelessWidget {
  const RequestDetailsScreen({
    super.key,
    required this.patient,
    required this.service,
  });

  final Patient patient;
  final NurseService service;

  // double get _finalPrice => service.price + _kTransportFee + _kPlatformFee;

  Future<void> _requestService(BuildContext context) async {
    final when = await showScheduleSheet(context);
    if (when == null || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final request = await RequestRepository().createDirectServiceRequest(
        patientId: patient.id,
        serviceId: service.id,
        cityAndDistrict: patient.cityAndDistrict,
        scheduledDate: when,
        scheduledTime: TimeOfDay.fromDateTime(when),
      );
      navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              DirectRequestDetailsScreen(patient: patient, request: request),
        ),
      );
    } on BusinessException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('حصل خطأ أثناء إرسال الطلب، حاولي تاني')),
      );
    }
  }
  // ───────────── ui ─────────────

  Widget _buildHeader(BuildContext context) {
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
              'تفاصيل الخدمة',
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

  Widget _buildAvatar() {
    return Container(
      width: 56,
      height: 56,
      decoration: const BoxDecoration(
        color: kSelectedBg,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.person, color: kBlue, size: 30),
    );
  }

  Widget _buildNurseRow() {
    return Row(
      children: [
        _buildAvatar(),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (service.nurse?.fullName ?? '').isEmpty
                    ? 'ممرض'
                    : service.nurse!.fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                (service.nurse?.city ?? '').isEmpty
                    ? 'ممرض مرخّص'
                    : 'ممرض مرخّص · ${service.nurse!.city}',
                style: const TextStyle(fontSize: 12, color: kGrey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoCard({
    required String title,
    required String body,
    String? trailing,
  }) {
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
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: kNavy,
                  ),
                ),
              ),
              if (trailing != null)
                Text(
                  trailing,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: kNavy,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(fontSize: 12.5, color: kNavy, height: 1.7),
          ),
        ],
      ),
    );
  }

  /*
  Widget _buildFinalPriceBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'السعر النهائي:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: kBlue,
                  ),
                ),
              ),
              Text(
                formatServicePrice(_finalPrice),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: kBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'سعر الممرض + المواصلات + المنصة',
            style: TextStyle(fontSize: 12.5, color: kBlue, height: 1.6),
          ),
        ],
      ),
    );
  }
  */

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: PrimaryButton(
                text: 'طلب الخدمة',
                onPressed: () => _requestService(context),
              ),
            ),
          ),
        ),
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
                _buildHeader(context),
                const SizedBox(height: 4),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    children: [
                      Text(
                        service.title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: kNavy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        service.area,
                        style: const TextStyle(
                          fontSize: 13,
                          color: kGrey,
                          height: 1.7,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildNurseRow(),
                      const SizedBox(height: 16),
                      _infoCard(
                        title: 'السعر:',
                        trailing: formatServicePrice(service.price),
                        body: 'هذا السعر لا يشمل الأدوات والمواصلات حسب المنطقة.',
                      ),
                      const SizedBox(height: 12),
                      _infoCard(
                        title: 'وصف الخدمة:',
                        body: service.description.isEmpty
                            ? 'لا يوجد وصف لهذه الخدمة.'
                            : service.description,
                      ),
                      if (service.tools.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _infoCard(
                          title: 'الأدوات المستخدمة:',
                          body: service.tools,
                        ),
                      ],
                      const SizedBox(height: 12),
                      _infoCard(
                        title: 'ساعات العمل:',
                        body: formatWorkHours(service),
                      ),
                      /*
                      const SizedBox(height: 12),
                      _buildFinalPriceBox(),
                      const SizedBox(height: 10),
                      Text(
                        'هذا السعر لا يشمل الأدوات الطبية. '
                        'رسوم المنصة ${formatServicePrice(_kPlatformFee)}.',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: kGrey,
                          height: 1.6,
                        ),
                      ),
                      */
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }
}
