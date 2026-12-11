import 'package:flutter/material.dart';

import '../../../core/colors/colors.dart';
import '../../nurse_services/models/services_model.dart';
import '../../nurse_services/repository/services_repository.dart';
import '../../patient_screens/models/patient_model.dart';
import '../../patient_screens/shared_widgets/patient_bottom_bar.dart';
import 'filters.dart';
import 'request_details.dart';

// ───────────── formats ─────────────

String formatServicePrice(num price) {
  final text = price % 1 == 0
      ? price.toInt().toString()
      : price.toStringAsFixed(2);
  return '${arabicDigits(text)} ج.م';
}

String _formatTimeOfDay(TimeOfDay t) {
  final period = t.hour >= 12 ? 'م' : 'ص';
  final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final mm = t.minute.toString().padLeft(2, '0');
  return '${arabicDigits(hour12)}:${arabicDigits(mm)} $period';
}

String formatWorkHours(NurseService s) {
  final base =
      'من ${_formatTimeOfDay(s.availableFrom)} إلى ${_formatTimeOfDay(s.availableTo)}';
  if (s.excludedDays.isEmpty) return base;
  return '$base · ما عدا: ${s.excludedDays.join('، ')}';
}

String _locationLine(NurseService s) {
  return [
    if (s.area.isNotEmpty) s.area,
    'متاح ${_formatTimeOfDay(s.availableFrom)}',
  ].join(' · ');
}

// ───────────── ui ─────────────

class UrgentRequestScreen extends StatefulWidget {
  const UrgentRequestScreen({super.key, required this.patient});

  final Patient patient;

  @override
  State<UrgentRequestScreen> createState() => _UrgentRequestScreenState();
}

class _UrgentRequestScreenState extends State<UrgentRequestScreen> {
  final _repo = NurseServiceRepository();

  UrgentFilters _filters = const UrgentFilters();
  List<NurseService> _services = [];
  bool _loading = true;
  bool _error = false;

  int _loadTicket = 0;

  String get _city =>
      widget.patient.cityAndDistrict.split(RegExp(r'[·\-]')).first.trim();

  ServiceFilters get _serviceFilters {
    final p = _filters.priceRange;
    return ServiceFilters(
      area: _filters.district,
      minPrice: (p != null && p.start > kPriceMin) ? p.start : null,
      maxPrice: (p != null && p.end < kPriceMax) ? p.end : null,
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ───────────── Data ─────────────

  Future<void> _load({bool silent = false}) async {
    final ticket = ++_loadTicket;

    if (!silent) {
      setState(() {
        _loading = true;
        _error = false;
      });
    }

    try {
      final services = await _repo.browseNurseServices(_serviceFilters);
      if (!mounted || ticket != _loadTicket) return;
      setState(() {
        _services = services;
        _loading = false;
        _error = false;
      });
    } catch (e, st) {
      debugPrint('UrgentRequestScreen._load failed: $e\n$st');
      if (!mounted || ticket != _loadTicket) return;
      if (silent) {
        _showMessage('تعذّر تحديث القائمة، حاولي تاني');
      } else {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ───────────── filters ─────────────

  Future<void> _pickArea() async {
    final result = await showAreaFilterSheet(
      context,
      city: _city,
      selected: _filters.district,
    );
    if (result == null || !mounted) return;
    setState(() => _filters = _filters.withDistrict(result.value));
    _load();
  }

  Future<void> _pickPrice() async {
    final result = await showPriceFilterSheet(
      context,
      selected: _filters.priceRange,
    );
    if (result == null || !mounted) return;
    setState(() => _filters = _filters.withPriceRange(result.value));
    _load();
  }

  void _clearFilters() {
    setState(() => _filters = const UrgentFilters());
    _load();
  }

  // ───────────── ui ─────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: kNavy),
            onPressed: () => Navigator.maybePop(context),
          ),
          const Expanded(
            child: Text(
              'اختر ممرضك مباشرة',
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
      ),
    );
  }

  Widget _buildFilters() {
    return Column(
      children: [
        FilterBar(
          label: '$_city · ${_filters.district ?? 'كل المناطق'}',
          onTap: _pickArea,
        ),
        const SizedBox(height: 10),
        FilterBar(
          label: 'السعر: ${priceFilterLabel(_filters.priceRange)}',
          onTap: _pickPrice,
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    final filtered = _filters.isActive;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 48, 8, 24),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: kSelectedBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              filtered
                  ? Icons.filter_alt_off_outlined
                  : Icons.medical_services_outlined,
              color: kBlue,
              size: 34,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            filtered
                ? 'مفيش خدمات مطابقة للفلاتر'
                : 'مفيش خدمات متاحة دلوقتي',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: kNavy,
            ),
          ),
          if (filtered)
            TextButton(
              onPressed: _clearFilters,
              child: const Text(
                'مسح الفلاتر',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: kBlue,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 48, 8, 24),
      child: Column(
        children: [
          const Text(
            'حصل خطأ أثناء تحميل الخدمات',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: kGrey, height: 1.7),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _load(),
            child: const Text(
              'إعادة المحاولة',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: kBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 60),
        child: Center(child: CircularProgressIndicator(color: kBlue)),
      );
    }
    if (_error) return _buildErrorState();
    if (_services.isEmpty) return _buildEmptyState();

    return Column(
      children: [
        for (final s in _services) ...[
          _ServiceCard(
            service: s,
            onDetails: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RequestDetailsScreen(
                    patient: widget.patient,
                    service: s,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 4),
                Expanded(
                  child: RefreshIndicator(
                    color: kBlue,
                    onRefresh: () => _load(silent: true),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      children: [
                        const Text(
                          'خدمة مناسبة، ورعاية قريبة',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: kNavy,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildFilters(),
                        const SizedBox(height: 16),
                        _buildResults(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: PatientBottomBar(
        currentIndex: 0,
        patient: widget.patient,
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, required this.onDetails});

  final NurseService service;
  final VoidCallback onDetails;

  Widget _buildAvatar() {
    return Container(
      width: 56,
      height: 56,
      decoration: const BoxDecoration(
        color: kSelectedBg,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.person, color: kBlue, size: 30),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nurse = service.nurse;
    final nurseName = (nurse == null || nurse.fullName.isEmpty)
        ? 'ممرض'
        : nurse.fullName;
    final city = nurse?.city ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            service.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildAvatar(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nurseName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: kNavy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      city.isEmpty ? 'ممرض مرخّص' : 'ممرض مرخّص · $city',
                      style: const TextStyle(fontSize: 12, color: kGrey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  _locationLine(service),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: kGrey),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatServicePrice(service.price),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: kBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: onDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: kBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'تفاصيل الخدمة',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
