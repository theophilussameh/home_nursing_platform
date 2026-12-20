import 'dart:async';

import 'package:flutter/material.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/models/nurse_model.dart';
import 'package:home_nursing_platform/features/nurse_screens/repositories/nurse_repository.dart';
import 'package:home_nursing_platform/features/nurse_screens/screens/edit_nurse_profile_screen.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/nursebottomnav.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NurseProfileScreen extends StatefulWidget {
  const NurseProfileScreen({
    super.key,
    this.repository,
    this.onEdit,
    this.onNavTap,
  });

  final NurseRepository? repository;

  /// بتتنادى لما يدوس على زرار "تعديل الملف الشخصي".
  /// الشاشة بتستنى لحد ما تخلص (يعني لحد ما شاشة التعديل تتقفل)
  /// وبعدها بتعيد تحميل البروفايل.
  final FutureOr<void> Function(Nurse nurse)? onEdit;

  /// بتتنادى لما يدوس على تاب تاني في البوتم ناف (0 الرئيسية، 1 الطلبات، 2 الرسائل، 3 حسابي)
  final ValueChanged<int>? onNavTap;

  @override
  State<NurseProfileScreen> createState() => _NurseProfileScreenState();
}

class _NurseProfileScreenState extends State<NurseProfileScreen> {
  late final NurseRepository _repo = widget.repository ?? NurseRepository();
  late Future<Nurse?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  /// async عشان أي exception (زي مفيش يوزر) يوصل للـ FutureBuilder
  /// ويظهر في شاشة الخطأ بدل ما يوقع initState.
  Future<Nurse?> _load() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) throw StateError('No signed-in user');
    return _repo.findNurseProfile(userId);
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _handleEdit(Nurse nurse) async {
    final onEdit = widget.onEdit;
    if (onEdit != null) {
      await onEdit(nurse);
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              EditNurseProfileScreen(nurse: nurse, repository: _repo),
        ),
      );
    }
    if (mounted) _reload();
  }

  /// يخفي رقم التليفون ويسيب آخر رقمين بس: 01012345619 -> *********19
  String _maskPhone(String phone) {
    if (phone.length <= 2) return phone;
    return '${'*' * (phone.length - 2)}${phone.substring(phone.length - 2)}';
  }

  void _handleNavTap(int index) {
    // لو هو بالفعل في تاب "حسابي" (index == 3) منعملش حاجة
    if (index == 3) return;

    final onNavTap = widget.onNavTap;
    if (onNavTap != null) {
      onNavTap(index);
    } else if (index == 0) {
      // fallback: يرجع للهوم لو onNavTap مش متمررة
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: false, // بدون سهم رجوع لأنها تاب رئيسي
          centerTitle: true,
          title: const Text(
            'الملف الشخصي',
            style: TextStyle(
              color: kNavy,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: NurseBottomNav(
            currentIndex: 3, // حسابي
            onTap: _handleNavTap,
          ),
        ),
        body: FutureBuilder<Nurse?>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: kBlue),
              );
            }
            if (snapshot.hasError || snapshot.data == null) {
              return _ErrorView(onRetry: _reload);
            }
            return _buildContent(snapshot.data!);
          },
        ),
      ),
    );
  }

  Widget _buildContent(Nurse nurse) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Header(nurse: nurse),
                if (nurse.isRejected &&
                    (nurse.rejectionReason?.trim().isNotEmpty ?? false)) ...[
                  const SizedBox(height: 16),
                  _RejectionBox(reason: nurse.rejectionReason!.trim()),
                ],
                const SizedBox(height: 28),
                _buildSyndicateCard(nurse),
                const SizedBox(height: 24),
                _buildContactCard(nurse),
              ],
            ),
          ),
        ),
        // زرار التعديل ثابت فوق البوتم ناف
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: OutlinedButton(
              onPressed: () => _handleEdit(nurse),
              style: OutlinedButton.styleFrom(
                foregroundColor: kBlue,
                backgroundColor: kBg,
                side: const BorderSide(color: kBlue, width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'تعديل الملف الشخصي',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) => Text(
    text,
    style: const TextStyle(
      color: kNavy,
      fontWeight: FontWeight.w700,
      fontSize: 16,
    ),
  );

  Widget _buildSyndicateCard(Nurse nurse) {
    final url = nurse.syndicateCardUrl;

    final placeholder = Container(
      color: kBg,
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image_outlined, color: kGrey),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sectionTitle('كارنيه نقابة التمريض'),
            const SizedBox(width: 8),
            _StatusBadge(nurse: nurse),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: (url == null || url.isEmpty)
                ? placeholder
                : Image.network(
                    url,
                    fit: BoxFit.cover,
                    loadingBuilder: (c, child, p) => p == null
                        ? child
                        : const Center(
                            child: CircularProgressIndicator(color: kBlue),
                          ),
                    errorBuilder: (c, e, s) => placeholder,
                  ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'الصورة مخصصة لحسابك ولا تظهر للمرضى.',
          style: TextStyle(color: kGrey, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildContactCard(Nurse nurse) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('بيانات التواصل'),
          const SizedBox(height: 14),
          _contactRow('رقم الموبايل', _maskPhone(nurse.phoneNumber)),
          const SizedBox(height: 12),
          _contactRow('البريد الإلكتروني', nurse.email, bold: true),
        ],
      ),
    );
  }

  Widget _contactRow(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: kGrey, fontSize: 13)),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            value,
            style: TextStyle(
              color: kNavy,
              fontSize: 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.nurse});

  final Nurse nurse;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = nurse.isApproved
        ? ('موثّق', const Color(0xFFDCFCE7), const Color(0xFF15803D))
        : nurse.isRejected
        ? ('مرفوض', const Color(0xFFFEE2E2), const Color(0xFFB91C1C))
        : ('قيد المراجعة', const Color(0xFFFEF3C7), const Color(0xFFB45309));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _RejectionBox extends StatelessWidget {
  const _RejectionBox({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'سبب الرفض',
            style: TextStyle(
              color: Color(0xFFB91C1C),
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            reason,
            style: const TextStyle(color: Color(0xFF7F1D1D), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.nurse});

  final Nurse nurse;

  @override
  Widget build(BuildContext context) {
    final (icon, text, color) = nurse.isApproved
        ? (Icons.verified_user_outlined, 'تم التحقق من الترخيص', kBlue)
        : nurse.isRejected
        ? (Icons.error_outline, 'تم رفض الحساب', const Color(0xFFB91C1C))
        : (
            Icons.hourglass_top_rounded,
            'حسابك قيد المراجعة',
            const Color(0xFFB45309),
          );

    final name = nurse.fullName.trim();
    final initial = name.isEmpty ? '?' : name.substring(0, 1);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nurse.fullName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'ممرض • ${nurse.age} سنة • ${nurse.city}',
                style: const TextStyle(color: kGrey, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 4),
                  Text(
                    text,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        CircleAvatar(
          radius: 36,
          backgroundColor: kNavy,
          child: Text(
            initial,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'حصلت مشكلة في تحميل البيانات',
            style: TextStyle(color: kNavy),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 180,
            child: ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: kBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('إعادة المحاولة'),
            ),
          ),
        ],
      ),
    );
  }
}
