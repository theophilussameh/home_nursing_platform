import 'package:flutter/material.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/models/nurse_model.dart';
import 'package:home_nursing_platform/features/nurse_screens/repositories/nurse_repository.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/nursebottomnav.dart';

/// صفحة تصفح الطلبات اللي نشرها المرضى.
class NurseBrowseRequestsScreen extends StatefulWidget {
  const NurseBrowseRequestsScreen({
    super.key,
    this.onOpenRequest,
  });

  /// بتتنادى لما الممرض يدوس "عرض التفاصيل وتقديم عرض".
  final void Function(PatientRequest request)? onOpenRequest;

  @override
  State<NurseBrowseRequestsScreen> createState() =>
      _NurseBrowseRequestsScreenState();
}

class _NurseBrowseRequestsScreenState extends State<NurseBrowseRequestsScreen> {
  static const _font = 'Cairo';
  static const _allCities = 'كل المدن';
  static const _allServices = 'كل الخدمات';
  static const _newest = 'الأحدث';
  static const _oldest = 'الأقدم';

  List<PatientRequest> _requests = [];
  bool _loading = true;
  String? _error;

  String _sort = _newest;
  String _city = _allCities;
  String _service = _allServices;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// TODO: مكان الربط بالداتا بيز.
  /// ارجّع هنا قايمة الطلبات المفتوحة اللي نشرها المرضى (الأحدث أولًا).
  Future<List<PatientRequest>> _fetchRequests() async {
    return [];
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

  List<PatientRequest> get _visible {
    final list = _requests.where((r) {
      final cityOk = _city == _allCities || r.city == _city;
      final serviceOk = _service == _allServices || r.serviceType == _service;
      return cityOk && serviceOk;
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
                currentIndex: 1,
                onTap: (i) {
                  if (i == 0) Navigator.of(context).maybePop();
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
    final cities = {for (final r in _requests) r.city}.toList();
    final services = {for (final r in _requests) r.serviceType}.toList();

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
            label: _city,
            options: [_allCities, ...cities],
            onSelected: (v) => setState(() => _city = v),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FilterChip(
            label: _service,
            options: [_allServices, ...services],
            onSelected: (v) => setState(() => _service = v),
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
                onTap: () => widget.onOpenRequest?.call(items[i]),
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
                      r.serviceType,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: kNavy,
                      ),
                    ),
                  ),
                  if (r.isNew)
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
                text: '${r.city} • ${r.district}',
              ),
              const SizedBox(height: 6),
              _InfoRow(
                icon: Icons.access_time,
                text: formatSchedule(r.scheduledAt, r.scheduledEndAt),
              ),
              const SizedBox(height: 8),
              // السعر + منذ كام
              Row(
                children: [
                  Text(
                    r.isNegotiable
                        ? 'السعر قابل للتفاوض'
                        : '${arabicNumber(r.price!)} ج.م',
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