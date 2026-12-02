import 'package:flutter/material.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/patient_screens/shared_widgets/custom_widget.dart';
import 'package:home_nursing_platform/features/nurse_screens/models/nurse_model.dart';

/// الصفحة الرئيسية للممرض.
/// البيانات من موديل [Nurse] (full_name, gender, city, status).
/// الأرباح والصورة مش موجودين في جدول nurses حاليًا، فهم باراميترات اختيارية.
class NurseHomeScreen extends StatefulWidget {
  const NurseHomeScreen({
    super.key,
    required this.nurse,
    this.availableEarnings = 0,
    this.avatarUrl,
    this.onBrowseRequests,
    this.onMyServices,
    this.onPreviousWork,
    this.onSupport,
    this.onBalance,
  });

  final Nurse nurse;
  final num availableEarnings;
  final String? avatarUrl;

  final VoidCallback? onBrowseRequests;
  final VoidCallback? onMyServices;
  final VoidCallback? onPreviousWork;
  final VoidCallback? onSupport;
  final VoidCallback? onBalance;

  @override
  State<NurseHomeScreen> createState() => _NurseHomeScreenState();
}

class _NurseHomeScreenState extends State<NurseHomeScreen> {
  int _tab = 0;

  static const _font = 'Cairo';

  bool get _isVerified => widget.nurse.status == 'approved';

  String get _roleLabel =>
      widget.nurse.gender == 'female' || widget.nurse.gender == 'أنثى'
      ? 'ممرضة مرخّصة'
      : 'ممرض مرخّص';

  /// 1250 -> ١٬٢٥٠
  String _arabicNumber(num value) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    final s = value.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('٬');
      buf.write(digits[int.parse(s[i])]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopBar(),
                      const SizedBox(height: 20),
                      _buildGreeting(),
                      const SizedBox(height: 16),
                      _buildEarningsCard(),
                      const SizedBox(height: 20),
                      const Text(
                        'تحب تبدأ بإيه؟',
                        style: TextStyle(
                          fontFamily: _font,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: kNavy,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _PrimaryActionCard(
                        icon: Icons.assignment_outlined,
                        title: 'تصفح الطلبات',
                        subtitle: 'طلبات جديدة من مرضى قريبين منك',
                        onTap: widget.onBrowseRequests,
                      ),
                      const SizedBox(height: 12),
                      _ActionCard(
                        icon: Icons.add,
                        title: 'خدماتي',
                        subtitle: 'عرّف المرضى بالخدمات اللي بتقدمها',
                        onTap: widget.onMyServices,
                      ),
                      const SizedBox(height: 12),
                      _ActionCard(
                        icon: Icons.history,
                        title: 'أعمالي السابقة',
                        subtitle: 'زياراتك المكتملة وتقييمات المرضى',
                        onTap: widget.onPreviousWork,
                      ),
                      const SizedBox(height: 12),
                      _ActionCard(
                        icon: Icons.headset_mic_outlined,
                        title: 'الدعم الفني',
                        subtitle: 'فريق رعاية معاك في كل خطوة',
                        onTap: widget.onSupport,
                      ),
                    ],
                  ),
                ),
              ),
              _buildBottomNav(),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Top bar ─────────────────────────
  Widget _buildTopBar() {
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Text(
            'رِعاية',
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: kNavy,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: kSelectedBg,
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

  // ───────────────────────── Greeting ─────────────────────────
  Widget _buildGreeting() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // الصورة (على اليمين في RTL)
        CircleAvatar(
          radius: 26,
          backgroundColor: kSelectedBg,
          backgroundImage: widget.avatarUrl != null
              ? NetworkImage(widget.avatarUrl!)
              : null,
          child: widget.avatarUrl == null
              ? const Icon(Icons.person, color: kBlue, size: 28)
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'أهلًا يا ${widget.nurse.fullName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'يوم جديد، ورعاية تصنع فرقًا',
                style: TextStyle(fontFamily: _font, fontSize: 12, color: kGrey),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (_isVerified) const _VerifiedBadge(),
                  Text(
                    '${widget.nurse.city} • $_roleLabel',
                    style: const TextStyle(
                      fontFamily: _font,
                      fontSize: 12,
                      color: kGrey,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ───────────────────────── Earnings ─────────────────────────
  Widget _buildEarningsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'أرباحك المتاحة',
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: kNavy,
                  ),
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: kBlue,
                  size: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${_arabicNumber(widget.availableEarnings)} ج.م',
            style: const TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 30,
              color: kBlue,
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: widget.onBalance,
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    'متابعة الرصيد',
                    style: TextStyle(
                      fontFamily: _font,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: kBlue,
                    ),
                  ),
                ),
                Icon(Icons.chevron_left, color: kBlue, size: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Bottom nav ─────────────────────────
  Widget _buildBottomNav() {
    const items = [
      (Icons.home_outlined, Icons.home_rounded, 'الرئيسية'),
      (Icons.assignment_outlined, Icons.assignment, 'الطلبات'),
      (Icons.chat_bubble_outline, Icons.chat_bubble, 'الرسائل'),
      (Icons.person_outline, Icons.person, 'حسابي'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kBorder)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: List.generate(items.length, (i) {
          final selected = _tab == i;
          final color = selected ? kBlue : kGrey;
          return Expanded(
            child: InkWell(
              onTap: () => setState(() => _tab = i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? items[i].$2 : items[i].$1,
                    color: color,
                    size: 24,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    items[i].$3,
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ═════════════════════════ Widgets صغيرة ═════════════════════════

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_user_outlined, color: kBlue, size: 14),
          SizedBox(width: 4),
          Text(
            'حساب موثّق',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w700,
              fontSize: 11,
              color: kBlue,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryActionCard extends StatelessWidget {
  const _PrimaryActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kBlue,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left, color: Colors.white, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: kSelectedBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: kBlue, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: kNavy,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        color: kGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left, color: kGrey, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}