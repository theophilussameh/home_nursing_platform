import 'package:flutter/material.dart';
import 'package:home_nursing_platform/features/nurse_screens/screens/signup.dart';
import '../../core/colors/colors.dart';
import '../patient_screens/shared_widgets/custom_widget.dart';
import '../patient_screens/screens/patient_signup.dart';

import 'login_screen.dart' show LoginScreen;

enum UserRole { nurse, patient }

class RoleScreen extends StatefulWidget {
  const RoleScreen({super.key});

  @override
  State<RoleScreen> createState() => _RoleScreenState();
}

class _RoleScreenState extends State<RoleScreen> {
  UserRole? _selected;
  void _onContinue() {
    if (_selected == UserRole.patient) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PatientSignupScreen()),
      );
    } else if (_selected == UserRole.nurse) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const NurseSignupScreen()),
      );
    }
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: kBlue,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: SizedBox(
              width: 34,
              height: 34,
              child: CustomPaint(painter: HouseIconPainter()),
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'أهلًا بيك في رِعاية',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: kNavy,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'اختار نوع حسابك علشان نبدأ معاك الخطوة المناسبة.',
          style: TextStyle(fontSize: 14, color: kGrey, height: 1.6),
        ),
      ],
    );
  }

  Widget _buildMiddle() {
    return Column(
      children: [
        RoleCard(
          title: 'ممرض',
          description: 'قدّم خدماتك ووصّل رعايتك لمرضى قريبين منك',
          icon: Icons.medical_services_outlined,
          selected: _selected == UserRole.nurse,
          onTap: () => setState(() => _selected = UserRole.nurse),
        ),
        const SizedBox(height: 14),
        RoleCard(
          title: 'مريض',
          description: 'محتاج رعاية تمريضية ليك أو لحد من أهلك',
          icon: Icons.volunteer_activism_outlined,
          selected: _selected == UserRole.patient,
          onTap: () => setState(() => _selected = UserRole.patient),
        ),
        const SizedBox(height: 18),
        TextButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            );
          },
          child: const Text(
            'لديك حساب بالفعل؟ تسجيل الدخول',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: kBlue,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Row(
      children: const [
        Icon(Icons.verified_user_outlined, size: 18, color: kBlue),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'بياناتك محفوظة، والممرضون بيتراجع ترخيصهم قبل تقديم الخدمة.',
            style: TextStyle(fontSize: 12, color: kGrey, height: 1.6),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                        child: Column(
                          children: [
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: _buildHeader(),
                            ),
                            const SizedBox(height: 28),
                            _buildMiddle(),
                            const Spacer(),
                            PrimaryButton(
                              text: 'متابعة',
                              onPressed: _selected == null ? null : _onContinue,
                            ),
                            const SizedBox(height: 16),
                            _buildFooter(),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class RoleCard extends StatelessWidget {
  const RoleCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? kSelectedBg : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? kBlue : kBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFE3EEFC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: kBlue, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: kNavy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: kGrey,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _RadioDot(selected: selected),
          ],
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? kBlue : const Color(0xFFC9D1DC),
          width: selected ? 2 : 1.5,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: kBlue,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
}
