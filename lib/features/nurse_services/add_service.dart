import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_nursing_platform/core/colors/colors.dart';
import 'package:home_nursing_platform/features/nurse_services/sharedwidget.dart';
import 'package:home_nursing_platform/features/nurse_services/models/services_model.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/arabic_format.dart';
import 'package:home_nursing_platform/features/nurse_screens/shared/nursebottomnav.dart';

/// شاشة (١٤ - إضافة خدمة) للممرض. بتشتغل كمان كشاشة "تعديل خدمة"
/// لو مرّرت [service].
///
/// لما المستخدم يدوس "حفظ الخدمة" بنرجّع الـ [NurseService] عن طريق
/// Navigator.pop. TODO: هنا يتحط استدعاء الـ repo (add / update) قبل الـ pop.
class AddServiceScreen extends StatefulWidget {
  const AddServiceScreen({super.key, this.service});

  /// لو موجودة = وضع التعديل.
  final NurseService? service;

  @override
  State<AddServiceScreen> createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  static const _font = 'Cairo';
  static const _noExclusion = 'بدون استثناء';
  // أسبوع مصر: السبت أول يوم. الأسماء من arabic_format.dart
  static final _days = [
    _noExclusion,
    arabicWeekdays[5], // السبت
    arabicWeekdays[6], // الأحد
    ...arabicWeekdays.sublist(0, 5), // الاثنين → الجمعة
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _toolsCtrl = TextEditingController();
  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();

  TimeOfDay? _from;
  TimeOfDay? _to;
  String _excludedDay = _noExclusion;
  bool _saving = false;

  bool get _isEdit => widget.service != null;

  @override
  void initState() {
    super.initState();
    final s = widget.service;
    if (s != null) {
      _nameCtrl.text = s.name;
      _priceCtrl.text = arabicNumber(s.price);
      _descCtrl.text = s.description;
      _toolsCtrl.text = s.toolsUsed;
      _from = s.from;
      _to = s.to;
      _fromCtrl.text = _formatTime(s.from);
      _toCtrl.text = _formatTime(s.to);
      _excludedDay = s.excludedDay ?? _noExclusion;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    _toolsCtrl.dispose();
    _fromCtrl.dispose();
    _toCtrl.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) => formatClock(t.hour, t.minute);

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  /// بيحوّل نص السعر (بأرقام عربي/إنجليزي) لرقم، أو null لو مش صحيح.
  num? _parsePrice(String? text) {
    final clean = fromArabicDigits((text ?? '').trim())
        .replaceAll('٬', '')
        .replaceAll(',', '')
        .replaceAll('٫', '.');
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final price = _parsePrice(_priceCtrl.text)!;
    final result = NurseService(
      id: widget.service?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameCtrl.text.trim(),
      price: price,
      description: _descCtrl.text.trim(),
      toolsUsed: _toolsCtrl.text.trim(),
      from: _from!,
      to: _to!,
      excludedDay: _excludedDay == _noExclusion ? null : _excludedDay,
      status: widget.service?.status ?? NurseServiceStatus.active,
    );

    setState(() => _saving = true);
    // TODO: await repo.addService(result) / repo.updateService(result)
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop(result);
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
                          controller: _nameCtrl,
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
                        AppDropdownField(
                          label: 'الأيام المستثناة',
                          hint: 'اختار اليوم',
                          items: _days,
                          value: _excludedDay,
                          onChanged: (v) =>
                              setState(() => _excludedDay = v ?? _noExclusion),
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