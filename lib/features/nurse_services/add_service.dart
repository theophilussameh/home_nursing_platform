import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_screens/screens/nurse_profile.dart';
import 'package:home_nursing_platform/features/nurse_services/repository/services_repository.dart';
import 'package:home_nursing_platform/features/nurse_services/sharedwidget.dart';
import 'package:home_nursing_platform/features/nurse_services/models/services_model.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/nursebottomnav.dart';
import 'package:home_nursing_platform/features/offer_screens/exceptions/business_exception.dart';
import 'package:home_nursing_platform/features/offer_screens/screens/browse_request.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

/// شاشة (١٤ - إضافة خدمة) للممرض. بتشتغل كمان كشاشة "تعديل خدمة"
/// لو مرّرت [service].
///
/// لما المستخدم يدوس "حفظ الخدمة" بنحفظ في الداتا بيز عن طريق
/// [NurseServiceRepository] (إضافة أو تعديل حسب الوضع)، وبعدها بنرجّع
/// الـ [NurseService] المحفوظ (بالـ id الحقيقي) عن طريق Navigator.pop.
/// لو الحفظ فشل بنفضل في الشاشة ونعرض الرسالة.
class AddServiceScreen extends StatefulWidget {
  const AddServiceScreen({super.key, this.service, this.nurseId});

  /// لو موجودة = وضع التعديل.
  final NurseService? service;

  /// رقم الممرض الحالي (auth.uid). لو مش متمرر بنقراه من الجلسة.
  final String? nurseId;

  @override
  State<AddServiceScreen> createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  static const _font = 'Cairo';

  // أسبوع مصر: السبت أول يوم. الأسماء من arabic_format.dart
  static final _days = [
    arabicWeekdays[5], // السبت
    arabicWeekdays[6], // الأحد
    ...arabicWeekdays.sublist(0, 5), // الاثنين → الجمعة
  ];

  final _repo = NurseServiceRepository();

  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _toolsCtrl = TextEditingController();
  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  final _daysCtrl = TextEditingController();

  TimeOfDay? _from;
  TimeOfDay? _to;
  String? _area;
  List<String> _excluded = [];
  bool _saving = false;

  bool get _isEdit => widget.service != null;

  String get _nurseId =>
      widget.nurseId ?? Supabase.instance.client.auth.currentUser?.id ?? '';

  @override
  void initState() {
    super.initState();
    final s = widget.service;
    if (s != null) {
      _titleCtrl.text = s.title;
      _priceCtrl.text = arabicNumber(s.price);
      _descCtrl.text = s.description;
      _toolsCtrl.text = s.tools;
      _area = s.area;
      _from = s.availableFrom;
      _to = s.availableTo;
      _fromCtrl.text = _formatTime(s.availableFrom);
      _toCtrl.text = _formatTime(s.availableTo);
      _excluded = List.of(s.excludedDays);
      _daysCtrl.text = _excluded.join('، ');
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    _toolsCtrl.dispose();
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _daysCtrl.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) => formatClock(t.hour, t.minute);

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontFamily: _font)),
      ),
    );
  }

  /// بيحوّل نص السعر (بأرقام عربي/إنجليزي) لرقم، أو null لو مش صحيح.
  num? _parsePrice(String? text) {
    final clean = fromArabicDigits(
      (text ?? '').trim(),
    ).replaceAll('٬', '').replaceAll(',', '').replaceAll('٫', '.');
    return num.tryParse(clean);
  }

  Future<void> _pickTime({required bool isFrom}) async {
    final initial = (isFrom ? _from : _to) ?? TimeOfDay.now();
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _from = picked;
        _fromCtrl.text = _formatTime(picked);
      } else {
        _to = picked;
        _toCtrl.text = _formatTime(picked);
      }
    });
  }

  /// اختيار أكتر من يوم مستثنى (شيت فيه checkboxes).
  Future<void> _pickDays() async {
    final temp = Set<String>.of(_excluded);
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setSheet) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'الأيام المستثناة',
                    style: TextStyle(
                      fontFamily: _font,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: kNavy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'اختار الأيام اللي مش بتشتغل فيها (ممكن أكتر من يوم)',
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 12,
                      color: kGrey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final d in _days)
                    CheckboxListTile(
                      value: temp.contains(d),
                      activeColor: kBlue,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        d,
                        style: const TextStyle(
                          fontFamily: _font,
                          fontSize: 14,
                          color: kNavy,
                        ),
                      ),
                      onChanged: (v) => setSheet(() {
                        v == true ? temp.add(d) : temp.remove(d);
                      }),
                    ),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    text: 'تأكيد',
                    // بنرجّعهم بنفس ترتيب الأسبوع
                    onPressed: () => Navigator.of(
                      ctx,
                    ).pop(_days.where(temp.contains).toList()),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (result == null) return;
    setState(() {
      _excluded = result;
      _daysCtrl.text = result.join('، ');
    });
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    final old = widget.service;

    // الـ id بيتولد في الداتا بيز، فبنبعت '' في وضع الإضافة.
    final draft = NurseService(
      id: old?.id ?? '',
      nurseId: _nurseId,
      title: _titleCtrl.text.trim(),
      price: _parsePrice(_priceCtrl.text)!,
      description: _descCtrl.text.trim(),
      tools: _toolsCtrl.text.trim(),
      area: _area!,
      availableFrom: _from!,
      availableTo: _to!,
      excludedDays: _excluded,
      isActive: old?.isActive ?? true,
    );

    setState(() => _saving = true);
    try {
      final saved = old == null
          ? await _repo.createNurseService(nurseId: _nurseId, service: draft)
          : await _repo.updateNurseService(
              serviceId: old.id,
              nurseId: _nurseId,
              title: draft.title,
              price: draft.price,
              description: draft.description,
              tools: draft.tools,
              area: draft.area,
              availableFrom: draft.availableFrom,
              availableTo: draft.availableTo,
              excludedDays: draft.excludedDays,
            );

      if (!mounted) return;
      _toast(old == null ? 'تمت إضافة الخدمة' : 'تم حفظ التعديلات');
      Navigator.of(context).pop(saved);
    } on BusinessException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('حصلت مشكلة، حاول تاني');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() => _saving = false);
    _toast(message);
  }

  // ───────────────────────── UI ─────────────────────────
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
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTopBar(),
                        const SizedBox(height: 12),
                        const Text(
                          'وضّح خدمتك وسعرها علشان المرضى يختاروك بثقة',
                          style: TextStyle(
                            fontFamily: _font,
                            fontSize: 12,
                            color: kGrey,
                          ),
                        ),
                        const SizedBox(height: 20),
                        AppTextField(
                          label: 'اسم الخدمة',
                          hint: 'غيار جروح منزلي',
                          controller: _titleCtrl,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'اكتب اسم الخدمة'
                              : null,
                        ),
                        _gap,
                        AppTextField(
                          label: 'سعر الخدمة',
                          hint: '١٠٠ ج.م',
                          controller: _priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9٠-٩.٫٬,]'),
                            ),
                          ],
                          validator: (v) {
                            final n = _parsePrice(v);
                            if (n == null || n <= 0) return 'اكتب سعر صحيح';
                            return null;
                          },
                        ),
                        _gap,
                        AppTextField(
                          label: 'وصف الخدمة',
                          hint: 'ملاحظاتك هنا',
                          controller: _descCtrl,
                          maxLines: 3,
                          minLines: 3,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                        ),
                        _gap,
                        AppTextField(
                          label: 'الأدوات المستخدمة',
                          hint: 'كانولا، معقم ...',
                          controller: _toolsCtrl,
                        ),
                        _gap,
                        AppDropdownField(
                          label: 'المنطقة',
                          hint: 'اختار المنطقة',
                          items: assiutAreas,
                          value: _area,
                          onChanged: (v) => setState(() => _area = v),
                          validator: (v) => v == null ? 'اختار المنطقة' : null,
                        ),
                        _gap,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'من',
                                hint: '١٠:٠٠ ص',
                                controller: _fromCtrl,
                                readOnly: true,
                                onTap: () => _pickTime(isFrom: true),
                                prefixIcon: _clockIcon,
                                validator: (_) =>
                                    _from == null ? 'اختار الوقت' : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppTextField(
                                label: 'إلى',
                                hint: '٨:٠٠ م',
                                controller: _toCtrl,
                                readOnly: true,
                                onTap: () => _pickTime(isFrom: false),
                                prefixIcon: _clockIcon,
                                validator: (_) {
                                  if (_to == null) return 'اختار الوقت';
                                  if (_from != null &&
                                      _minutes(_to!) <= _minutes(_from!)) {
                                    return 'لازم يكون بعد البداية';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        _gap,
                        AppTextField(
                          label: 'الأيام المستثناة',
                          hint: 'بدون استثناء',
                          controller: _daysCtrl,
                          readOnly: true,
                          onTap: _pickDays,
                          prefixIcon: const Icon(
                            Icons.event_busy_outlined,
                            color: kBlue,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: PrimaryButton(
                  text: 'حفظ الخدمة',
                  isLoading: _saving,
                  onPressed: _saving ? null : _save,
                ),
              ),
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

  Widget _buildTopBar() {
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            _isEdit ? 'تعديل الخدمة' : 'أضف خدمة',
            style: const TextStyle(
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
                child: const Icon(Icons.arrow_forward, color: kBlue, size: 20),
              ),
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

  static const _gap = SizedBox(height: 16);
  static const _clockIcon = Icon(Icons.access_time, color: kBlue, size: 20);
}
