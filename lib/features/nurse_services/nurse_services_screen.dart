import 'package:flutter/material.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_services/models/services_model.dart';
import 'package:home_nursing_platform/features/nurse_services/add_service.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/nursebottomnav.dart';
import 'package:home_nursing_platform/features/nurse_services/repository/services_repository.dart';
import 'package:home_nursing_platform/features/offer_screens/exceptions/business_exception.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

/// شاشة (١٥ - خدماتي) للممرض.
/// بتحمّل خدمات الممرض من الداتا بيز عن طريق [NurseServiceRepository]،
/// وبتعرض عدّاد "خدمتان نشطتان من ٣ خدمات"، وبتسمح بالإضافة والتعديل
/// وتفعيل/إيقاف الخدمة مؤقتًا.
class MyServicesScreen extends StatefulWidget {
  const MyServicesScreen({
    super.key,
    this.nurseId,
    this.onAddService,
    this.onEditService,
  });

  /// رقم الممرض الحالي (auth.uid). لو مش متمرر بنقراه من الجلسة.
  final String? nurseId;

  /// لو متمررين، بيتنفذوا بدل الفتح الافتراضي لشاشة الإضافة/التعديل
  /// (وقتها إنتِ المسؤولة عن إعادة تحميل القايمة).
  final VoidCallback? onAddService;
  final ValueChanged<NurseService>? onEditService;

  @override
  State<MyServicesScreen> createState() => _MyServicesScreenState();
}

class _MyServicesScreenState extends State<MyServicesScreen> {
  static const _font = 'Cairo';

  final _repo = NurseServiceRepository();

  MyServicesResult _result = const MyServicesResult(services: []);
  bool _loading = true;
  bool _error = false;

  /// رقم الخدمة اللي بتتغيّر حالتها دلوقتي (عشان نقفل السويتش بتاعها).
  String? _busyServiceId;

  List<NurseService> get _services => _result.services;

  String get _nurseId =>
      widget.nurseId ?? Supabase.instance.client.auth.currentUser?.id ?? '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ───────────── البيانات ─────────────

  /// silent = true وقت السحب للتحديث أو بعد الإضافة/التعديل
  /// (من غير دايرة تحميل بتغطي الصفحة).
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = false;
      });
    }

    try {
      final result = await _repo.getMyNurseServices(_nurseId);
      if (!mounted) return;
      setState(() {
        _result = result;
        _loading = false;
        _error = false;
      });
    } catch (_) {
      if (!mounted) return;
      if (silent) {
        // بنسيب القايمة اللي معروضة زي ما هي ونبلّغ بس.
        _toast('تعذّر تحديث الخدمات');
      } else {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontFamily: _font)),
      ),
    );
  }

  // ───────────── Actions ─────────────

  Future<void> _addService() async {
    if (widget.onAddService != null) return widget.onAddService!();
    final created = await Navigator.of(context).push<NurseService>(
      MaterialPageRoute(builder: (_) => AddServiceScreen(nurseId: _nurseId)),
    );
    if (created != null && mounted) _load(silent: true);
  }

  Future<void> _editService(NurseService service) async {
    if (widget.onEditService != null) return widget.onEditService!(service);
    final updated = await Navigator.of(context).push<NurseService>(
      MaterialPageRoute(
        builder: (_) => AddServiceScreen(service: service, nurseId: _nurseId),
      ),
    );
    if (updated != null && mounted) _load(silent: true);
  }

  /// تفعيل/إيقاف الخدمة مؤقتًا.
  Future<void> _toggleService(NurseService service) async {
    if (_busyServiceId != null) return;

    setState(() => _busyServiceId = service.id);
    try {
      final updated = await _repo.toggleServiceStatus(
        serviceId: service.id,
        nurseId: _nurseId,
        isActive: !service.isActive,
      );
      if (!mounted) return;
      setState(() {
        _result = MyServicesResult(
          services: [
            for (final s in _services) s.id == updated.id ? updated : s,
          ],
        );
      });
    } on BusinessException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('حصلت مشكلة، حاول تاني');
    } finally {
      if (mounted) setState(() => _busyServiceId = null);
    }
  }

  // ───────────── نصوص ─────────────

  /// مثال: "خدمتان نشطتان من ٣ خدمات" / "خدمة نشطة واحدة من خدمتين".
  String _countText(MyServicesResult r) {
    String n(int v) => toArabicDigits(v.toString());
    final active = r.activeCount;
    final total = r.totalCount;

    final activePart = active == 0
        ? 'مفيش خدمات نشطة'
        : active == 1
        ? 'خدمة نشطة واحدة'
        : active == 2
        ? 'خدمتان نشطتان'
        : '${n(active)} ${active <= 10 ? 'خدمات' : 'خدمة'} نشطة';

    final totalPart = total == 1
        ? 'خدمة واحدة'
        : total == 2
        ? 'خدمتين'
        : '${n(total)} ${total <= 10 ? 'خدمات' : 'خدمة'}';

    return '$activePart من $totalPart';
  }

  // ───────────── UI ─────────────

  @override
  Widget build(BuildContext context) {
    final showCount = !_loading && !_error && _services.isNotEmpty;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  color: kBlue,
                  onRefresh: () => _load(silent: true),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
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
                        if (showCount) ...[
                          const SizedBox(height: 6),
                          Text(
                            _countText(_result),
                            style: const TextStyle(
                              fontFamily: _font,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                              color: kBlue,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        _buildAddButton(),
                        const SizedBox(height: 16),
                        _buildServices(),
                      ],
                    ),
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

  Widget _buildServices() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator(color: kBlue)),
      );
    }
    if (_error) return _ErrorState(onRetry: _load);
    if (_services.isEmpty) return const _EmptyState();

    return Column(
      children: [
        for (final s in _services) ...[
          _ServiceCard(
            service: s,
            busy: _busyServiceId == s.id,
            onEdit: () => _editService(s),
            onToggle: () => _toggleService(s),
          ),
          const SizedBox(height: 12),
        ],
      ],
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
  const _ServiceCard({
    required this.service,
    required this.busy,
    required this.onEdit,
    required this.onToggle,
  });

  final NurseService service;

  /// بيتغيّر حالة الخدمة دلوقتي (بنعرض دايرة تحميل بدل السويتش).
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  static const _font = 'Cairo';

  String _time(TimeOfDay t) => formatClock(t.hour, t.minute);

  Widget _buildSwitch() {
    if (busy) {
      return const SizedBox(
        width: 48,
        height: 32,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: kBlue),
          ),
        ),
      );
    }

    return Transform.scale(
      scale: 0.8,
      child: Switch(
        value: service.isActive,
        onChanged: (_) => onToggle(),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? Colors.white : kGrey,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? kBlue : kBorder,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    );
  }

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
              const SizedBox(width: 2),
              _buildSwitch(),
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Text(
            'حصل خطأ أثناء تحميل خدماتك',
            style: TextStyle(fontFamily: 'Cairo', fontSize: 13, color: kGrey),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'إعادة المحاولة',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: kBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
