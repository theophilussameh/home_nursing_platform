import 'package:flutter/material.dart';
import '../shared_widgets/custom_widget.dart';
import '../../../core/colors/colors.dart';
import '../models/patient_model.dart';
import '../repositories/patient_repository.dart';
import '../../request_screens/screens/make_post.dart';
import '../../request_screens/screens/requests.dart';
import '../shared_widgets/patient_bottom_bar.dart';
import '../../urgent_request_screens/screens/urgent_request.dart';

class MainPatientScreen extends StatefulWidget {
  const MainPatientScreen({super.key, required this.patient});

  final Patient patient;

  @override
  State<MainPatientScreen> createState() => _MainPatientScreenState();
}

class _MainPatientScreenState extends State<MainPatientScreen> {
  late Patient patient = widget.patient;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final fresh = await PatientRepository().findPatientProfile(
        widget.patient.id,
      );
      if (!mounted || fresh == null) return;
      setState(() => patient = fresh);
    } catch (e) {
      debugPrint('Home refresh failed: $e');
    }
  }

  String get _city =>
      patient.cityAndDistrict.split(RegExp(r'[·\-]')).first.trim();

  // ───────────── ui ─────────────

  Widget _buildHeader() {
    return Row(
      children: [
        const SizedBox(width: 38), // مساحة فاضية عشان العنوان يفضل في النص
        const Expanded(
          child: Text(
            'رِعاية',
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
    );
  }

  Widget _buildBody(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 28),
                Text(
                  'أهلًا يا ${patient.fullName}',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: kNavy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$_city · رعاية مطمئنة في بيتك',
                  style: const TextStyle(fontSize: 13, color: kGrey),
                ),
                const SizedBox(height: 20),
                ActionCard(
                  title: 'طلباتي الحالية',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RequestsScreen(patient: patient),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 28),
                const Text(
                  'تحب نساعدك إزاي؟',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: kNavy,
                  ),
                ),
                const SizedBox(height: 14),
                ActionCard(
                  icon: Icons.add,
                  title: 'اطلب ممرض',
                  subtitle: 'وصّف احتياجك واستقبل عروض الممرضين',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MakePostScreen(patient: patient),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                ActionCard(
                  icon: Icons.medical_services_outlined,
                  title: 'طلب تمريض مستعجل',
                  subtitle: 'للتواصل مع ممرض بشكل عاجل وقريب من مكانك',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UrgentRequestScreen(patient: patient),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                ActionCard(
                  icon: Icons.history,
                  title: 'ممرضين تعاملت معهم',
                  subtitle: 'اطلبي رعاية من ممرض تعرفيه',
                  onTap: () {
                    // TODO: صفحة الممرضين السابقين
                  },
                ),
                const SizedBox(height: 12),
                ActionCard(
                  icon: Icons.headset_mic_outlined,
                  title: 'الدعم الفني',
                  subtitle: 'فريق رعاية معاكي في كل خطوة',
                  onTap: () {
                    // TODO : صفحة الدعم الفني
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: kBorder)),
      ),
      child: BottomNavigationBar(
        currentIndex: 0,
        onTap: (i) {
          // TODO: التنقل بين التابات لما الصفحات تجهز
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        elevation: 0,
        selectedItemColor: kBlue,
        unselectedItemColor: kGrey,
        selectedLabelStyle: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          fontFamily: 'Cairo',
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 11.5,
          fontFamily: 'Cairo',
        ),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'طلباتي',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'الرسائل',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'حسابي',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: _buildBody(context),
      bottomNavigationBar: PatientBottomBar(currentIndex: 0, patient: patient),
    );
  }
}
