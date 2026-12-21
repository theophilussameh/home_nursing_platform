import 'package:flutter/material.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/screens/nurse_profile.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/nursebottomnav.dart';
import 'package:home_nursing_platform/features/offer_screens/screens/nurse_request_details.dart';
import 'package:home_nursing_platform/features/request_screens/models/request_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// الطلب بيتعتبر "جديد" لو اتنشر من أقل من 24 ساعة.
bool _isNewRequest(PatientRequest r) =>
    DateTime.now().difference(r.createdAt) < const Duration(hours: 24);

/// صفحة تصفح الطلبات اللي نشرها المرضى.
class NurseBrowseRequestsScreen extends StatefulWidget {
  const NurseBrowseRequestsScreen({
    super.key,
    required this.nurseId,
    this.onOpenRequest,
  });

  /// رقم الممرض الحالي (auth.uid) — بيتمرر لشاشة التفاصيل لتقديم/إلغاء العرض.
  final String nurseId;

  /// بتتنادى لما الممرض يدوس "عرض التفاصيل وتقديم عرض".
  /// لو null، بنفتح شاشة التفاصيل الافتراضية.
  final void Function(PatientRequest request)? onOpenRequest;

  @override
  State<NurseBrowseRequestsScreen> createState() =>
      _NurseBrowseRequestsScreenState();
}

class _NurseBrowseRequestsScreenState extends State<NurseBrowseRequestsScreen> {
  static const _font = 'Cairo';
  static const _allLocations = 'كل المناطق';
  static const _newest = 'الأحدث';
  static const _oldest = 'الأقدم';

  /// نفس قيم الـ enum اللي اسمه assiut_area في الداتابيز.
  static const _assiutAreas = [
    'حي شرق أسيوط',
    'حي غرب أسيوط',
    'مركز أسيوط',
    'ديروط',
    'القوصية',
    'منفلوط',
    'أبنوب',
    'الفتح',
    'ساحل سليم',
    'البداري',
    'صدفا',
    'أبو تيج',
    'الغنايم',
  ];

  List<PatientRequest> _requests = [];
  bool _loading = true;
  String? _error;

  String _sort = _newest;
  String _location = _allLocations;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// بتجيب الطلبات المفتوحة اللي نشرها المرضى (الأحدث أولًا).
  Future<List<PatientRequest>> _fetchRequests() async {
    final data =
        await Supabase.instance.client.rpc('get_open_requests')
            as List<dynamic>;
    return data
        .map((e) => PatientRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _fetchRequests();
      if (!mounted) return;
      setState(() {
        _requests = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'حصلت مشكلة في تحميل الطلبات';
        _loading = false;
      });
    }
  }

  Future<void> _openRequest(PatientRequest r) async {
    if (widget.onOpenRequest != null) return widget.onOpenRequest!(r);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            NurseRequestDetailsScreen(request: r, nurseId: widget.nurseId),
      ),
    );
    if (mounted) _load(); // يحدّث القايمة بعد الرجوع
  }

  List<PatientRequest> get _visible {
    final list = _requests.where((r) {
      return _location == _allLocations ||
          r.cityAndDistrict.contains(_location);
    }).toList();
    list.sort(
      (a, b) => _sort == _newest
          ? b.createdAt.compareTo(a.createdAt)
          : a.createdAt.compareTo(b.createdAt),
    );
    return list;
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  children: [
                    _buildTopBar(),
                    const SizedBox(height: 16),
                    _buildFilters(),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              Expanded(child: _buildBody()),
              NurseBottomNav(
  currentIndex: 0,
  onTap: (i) {
    if (i == 1) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => NurseBrowseRequestsScreen(
            nurseId:
                widget.nurseId ?? Supabase.instance.client.auth.currentUser!.id,
          ),
        ),
      );
    }
    if (i == 3) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const NurseProfileScreen(),
        ),
      );
    }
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
            'تصفح الطلبات',
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: kNavy,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_forward, color: kNavy),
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

  // ───────────────────────── Filters ─────────────────────────
  Widget _buildFilters() {
    return Row(
      children: [
        Expanded(
          child: _FilterChip(
            label: _sort,
            options: const [_newest, _oldest],
            onSelected: (v) => setState(() => _sort = v),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FilterChip(
            label: _location,
            options: const [_allLocations, ..._assiutAreas],
            onSelected: (v) => setState(() => _location = v),
          ),
        ),
      ],
    );
  }

  // ───────────────────────── Body ─────────────────────────
  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: kBlue));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              style: const TextStyle(fontFamily: _font, color: kGrey),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _load,
              child: const Text(
                'حاول تاني',
                style: TextStyle(fontFamily: _font, color: kBlue),
              ),
            ),
          ],
        ),
      );
    }

    final items = _visible;
    return RefreshIndicator(
      color: kBlue,
      onRefresh: _load,
      child: items.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 120),
                Center(
                  child: Text(
                    'مفيش طلبات متاحة دلوقتي',
                    style: TextStyle(fontFamily: _font, color: kGrey),
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _RequestCard(
                request: items[i],
                onTap: () => _openRequest(items[i]),
              ),
            ),
    );
  }
}

// ═════════════════════════ Widgets ═════════════════════════

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.options,
    required this.onSelected,
  });

  final String label;
  final List<String> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: onSelected,
      color: Colors.white,
      itemBuilder: (_) => [
        for (final o in options)
          PopupMenuItem(
            value: o,
            child: Text(
              o,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                fontWeight: o == label ? FontWeight.w800 : FontWeight.w400,
                color: o == label ? kBlue : kNavy,
              ),
            ),
          ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: kSelectedBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: kNavy,
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, color: kNavy, size: 18),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, this.onTap});

  final PatientRequest request;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final scheduledAt = r.scheduledAt;
    final price = r.suggestedPrice;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder),
            boxShadow: [
              BoxShadow(
                color: kNavy.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // العنوان + شارة "جديد"
              Row(
                children: [
                  Expanded(
                    child: Text(
                      r.title,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: kNavy,
                      ),
                    ),
                  ),
                  if (_isNewRequest(r))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: kSelectedBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'جديد',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          color: kBlue,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _InfoRow(
                icon: Icons.location_on_outlined,
                text: r.cityAndDistrict,
              ),
              const SizedBox(height: 6),
              _InfoRow(
                icon: Icons.access_time,
                text: scheduledAt == null
                    ? 'الموعد غير محدد'
                    : formatSchedule(scheduledAt, null),
              ),
              const SizedBox(height: 8),
              // السعر المقترح + منذ كام
              Row(
                children: [
                  Text(
                    price == null
                        ? 'السعر قابل للتفاوض'
                        : '${arabicNumber(price)} ج.م',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: kBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    timeAgo(r.createdAt),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10,
                      color: kGrey,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'عرض التفاصيل وتقديم عرض',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: kBlue,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_left, color: kBlue, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: kBlue, size: 16),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12,
              color: kGrey,
            ),
          ),
        ),
      ],
    );
  }
}