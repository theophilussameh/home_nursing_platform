import 'package:flutter/material.dart';
import '../../core/colors/colors.dart';
import '../patient_screens/shared_widgets/custom_widget.dart';
import 'role.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Widget _buildLogo() {
    return Container(
      width: 230,
      height: 230,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFD3E3F8)),
      ),
      child: Container(
        width: 184,
        height: 184,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Container(
          width: 94,
          height: 94,
          decoration: BoxDecoration(
            color: kBlue,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Center(
            child: SizedBox(
              width: 56,
              height: 56,
              child: CustomPaint(painter: HouseIconPainter()),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTexts() {
    return Column(
      children: const [
        Text(
          'رِعاية',
          style: TextStyle(
            fontSize: 44,
            fontWeight: FontWeight.w800,
            color: kBlue,
          ),
        ),
        SizedBox(height: 12),
        Text(
          'رعاية تطمّنك، في بيتك',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: kNavy,
          ),
        ),
        SizedBox(height: 12),
        Text(
          'بنوصلك بممرضين مرخّصين\nلرعاية آمنة وقريبة منك',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: kGrey, height: 1.7),
        ),
      ],
    );
  }

  Widget _buildBottom(BuildContext context) {
    return Column(
      children: [
        PrimaryButton(
          text: 'متابعة',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const RoleScreen()),
            );
          },
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.verified_user_outlined, size: 18, color: kBlue),
            SizedBox(width: 6),
            Text(
              'تمريض مرخّص · رعاية موثوقة',
              style: TextStyle(fontSize: 12, color: kNavy),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'معاك من أول خطوة',
          style: TextStyle(fontSize: 11, color: kGrey),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              _buildLogo(),
              const SizedBox(height: 28),
              _buildTexts(),
              const Spacer(flex: 3),
              _buildBottom(context),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
