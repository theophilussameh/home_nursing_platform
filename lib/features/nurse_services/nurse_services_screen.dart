import 'package:flutter/material.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_services/models/services_model.dart';
import 'package:home_nursing_platform/features/nurse_services/add_service.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/nursebottomnav.dart';
/// شاشة (١٥ - خدماتي) للممرض.
/// حاليًا بتعرض داتا وهمية. لما الـ repo يجهز:
///  - مرّر [services] من برّه (أو حمّلها من الـ Bloc/Provider).
///  - اربط [onAddService] و [onEditService] بشاشة (١٤ - إضافة خدمة).
class MyServicesScreen extends StatefulWidget {
  const MyServicesScreen({
    super.key,
    this.services,
    this.onAddService,
    this.onEditService,
  });

  /// لو null بنستخدم داتا وهمية.
  final List<NurseService>? services;
  final VoidCallback? onAddService;
  final ValueChanged<NurseService>? onEditService;

  @override
  State<MyServicesScreen> createState() => _MyServicesScreenState();
}

class _MyServicesScreenState extends State<MyServicesScreen> {
  static const _font = 'Cairo';

  // داتا وهمية مؤقتة (TODO: تتشال لما الـ repo يتضاف)
  static const _fakeServices = [
    NurseService(
      id: '1',
      title: 'غيار جروح منزلي',
      price: 100,
      area: 'مركز أسيوط',
      availableFrom: TimeOfDay(hour: 9, minute: 0),
      availableTo: TimeOfDay(hour: 20, minute: 0),
    ),
    NurseService(
      id: '2',
      title: 'متابعة ضغط وسكر',
      price: 60,
      area: 'مركز أسيوط',
      availableFrom: TimeOfDay(hour: 9, minute: 0),
      availableTo: TimeOfDay(hour: 20, minute: 0),
    ),
    NurseService(
      id: '3',
      title: 'رعاية مسن بالمنزل',
      price: 60,
      area: 'مركز أسيوط',
      availableFrom: TimeOfDay(hour: 9, minute: 0),
      availableTo: TimeOfDay(hour: 20, minute: 0),
      isActive: false,
    ),
  ];

  // نسخة قابلة للتعديل عشان الإضافة/التعديل يظهروا في الشاشة.
  // TODO: تتشال لما الداتا تيجي من الـ repo.
  late final List<NurseService> _services = List.of(
    widget.services ?? _fakeServices,
  );

  Future<void> _addService() async {
    if (widget.onAddService != null) return widget.onAddService!();
    final created = await Navigator.of(context).push<NurseService>(
      MaterialPageRoute(builder: (_) => const AddServiceScreen()),
    );
    if (created != null && mounted) setState(() => _services.add(created));
  }

  Future<void> _editService(NurseService service) async {
    if (widget.onEditService != null) return widget.onEditService!(service);
    final updated = await Navigator.of(context).push<NurseService>(
      MaterialPageRoute(builder: (_) => AddServiceScreen(service: service)),
    );
    if (updated != null && mounted) {
      final i = _services.indexWhere((e) => e.id == updated.id);
      if (i != -1) setState(() => _services[i] = updated);
    }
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
                      const Text(
                        'خدماتك في رعاية',
                        style: TextStyle(
                          fontFamily: _font,
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: kNavy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'عملاؤك بيشوفوها من صفحة الخدمات',
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 12,
                          color: kGrey,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildAddButton(),
                      const SizedBox(height: 16),
                      if (_services.isEmpty)
                        const _EmptyState()
                      else
                        for (final s in _services) ...[
                          _ServiceCard(
                            service: s,
                            onEdit: () => _editService(s),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                ),
              ),
              NurseBottomNav(
                currentIndex: 0,
                onTap: (i) {
                  // 0 = الرئيسية -> رجوع للهوم.
                  if (i == 0) Navigator.of(context).maybePop();
                  // TODO: باقي التابات لما تتربط.
                },
              ),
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
            'خدماتي',
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: kNavy,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: kSelectedBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                // في الـ RTL السهم ده بيشاور لليمين = رجوع
                child: const Icon(Icons.arrow_forward, color: kBlue, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: _addService,
        style: ElevatedButton.styleFrom(
          backgroundColor: kBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Text(
          'أضف خدمة جديدة',
          style: TextStyle(
            fontFamily: _font,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════ Widgets صغيرة ═════════════════════════

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, required this.onEdit});

  final NurseService service;
  final VoidCallback onEdit;

  static const _font = 'Cairo';

  String _time(TimeOfDay t) => formatClock(t.hour, t.minute);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            service.title,
            style: const TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'من ${arabicNumber(service.price)} ج.م / للزيارة',
            style: const TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: kBlue,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.access_time, size: 14, color: kBlue),
              const SizedBox(width: 4),
              Text(
                '${_time(service.availableFrom)} - ${_time(service.availableTo)}',
                style: const TextStyle(
                  fontFamily: _font,
                  fontSize: 11,
                  color: kGrey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                onTap: onEdit,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_outlined, size: 14, color: kBlue),
                    SizedBox(width: 4),
                    Text(
                      'تعديل الخدمة',
                      style: TextStyle(
                        fontFamily: _font,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: kBlue,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _StatusChip(isActive: service.isActive),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final active = isActive;
    final fg = active ? const Color(0xFF1B8A4B) : const Color(0xFFB26A00);
    final bg = active ? const Color(0xFFE6F6EC) : const Color(0xFFFFF1DC);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'نشطة' : 'متوقفة مؤقتًا',
        style: TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w700,
          fontSize: 11,
          color: fg,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Text(
          'لسه مضفتش أي خدمات',
          style: TextStyle(fontFamily: 'Cairo', fontSize: 13, color: kGrey),
        ),
      ),
    );
  }
}