import 'package:flutter/material.dart';
import 'package:home_nursing_platform/features/patient_screens/models/patient_model.dart';
import 'package:home_nursing_platform/features/patient_screens/repositories/patient_repository.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/patient_screens/shared_widgets/patient_bottom_bar.dart';
import 'edit_pprofile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../starting_screens/login_screen.dart';

class PatientProfileScreen extends StatefulWidget {
  const PatientProfileScreen({super.key, required this.patient});

  final Patient patient;

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  late Patient _patient = widget.patient;
  final _repo = PatientRepository();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final fresh = await _repo.findPatientProfile(widget.patient.id);
      if (!mounted || fresh == null) return;
      setState(() => _patient = fresh);
    } catch (e) {
      debugPrint('Profile refresh failed: $e');
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('متأكدة إنك عايزة تسجلي خروج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('رجوع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'تسجيل الخروج',
              style: TextStyle(
                color: Color(0xFFD64545),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await Supabase.instance.client.auth.signOut();
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      debugPrint('Logout failed: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('حصل خطأ أثناء تسجيل الخروج، حاولي تاني')),
      );
    }
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back, color: kNavy),
          ),
          const Expanded(
            child: Text(
              'ملف شخصي',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: kNavy,
              ),
            ),
          ),
          Container(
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
        ],
      ),
    );
  }

  Widget _buildIdentity() {
    final city = _patient.cityAndDistrict.split('-').first;

    return Row(
      children: [
        const CircleAvatar(
          radius: 38,
          backgroundColor: Color(0xFFD6E6FB),
          child: Icon(Icons.person, size: 40, color: kBlue),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _patient.fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '• $city',
                style: const TextStyle(fontSize: 13, color: kGrey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _maskPhone(String phone) {
    if (phone.length <= 2) return phone;
    final lastTwo = phone.substring(phone.length - 2);
    return '•••• ••• ••$lastTwo';
  }

  Widget _infoRow(String label, String value, {TextDirection? valueDirection}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13.5, color: kGrey)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textDirection: valueDirection,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: kBlue,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContactCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'بيانات التواصل',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 16),
          _infoRow(
            'رقم الموبايل',
            _maskPhone(_patient.phoneNumber),
            valueDirection: TextDirection.ltr,
          ),
          const SizedBox(height: 14),
          _infoRow('البريد الإلكتروني', _patient.email),
        ],
      ),
    );
  }

  Widget _buildPrivacyNote() {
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
              'عنوانك التفصيلي خاص. مش بيظهر لأي ممرض إلا بعد قبوله للزيارة '
              'وموافقتك على المشاركة.',
              style: TextStyle(fontSize: 12.5, color: kGrey, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout, size: 20),
        label: const Text(
          'تسجيل الخروج',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFD64545),
          side: const BorderSide(color: Color(0xFFD64545), width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildEditButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: () async {
          final updated = await Navigator.push<Patient>(
            context,
            MaterialPageRoute(
              builder: (_) => EditPprofileScreen(patient: _patient),
            ),
          );
          if (updated != null) setState(() => _patient = updated);
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: kBlue,
          side: const BorderSide(color: kBlue, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Text(
          'تعديل الملف الشخصي',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: PatientBottomBar(currentIndex: 3, patient: _patient),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  _buildIdentity(),
                  const SizedBox(height: 20),
                  _buildContactCard(),
                  const SizedBox(height: 16),
                  _buildPrivacyNote(),
                  const SizedBox(height: 20),
                  _buildEditButton(context),
                  const SizedBox(height: 12),
                  _buildLogoutButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
