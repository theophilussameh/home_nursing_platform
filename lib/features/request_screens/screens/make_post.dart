import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_nursing_platform/features/request_screens/screens/arabic_formatters%20.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/colors/colors.dart';
import '../repositories/request_repository.dart';
import '../../patient_screens/models/patient_model.dart';
import '../../patient_screens/shared_widgets/custom_widget.dart';
import 'requests.dart';

/// صفحة "انشر طلبك" — بتفتح من زرار "اطلب ممرض" في الصفحة الرئيسية.
class MakePostScreen extends StatefulWidget {
  const MakePostScreen({super.key, required this.patient});

  final Patient patient;

  @override
  State<MakePostScreen> createState() => _MakePostScreenState();
}

class _MakePostScreenState extends State<MakePostScreen> {
  final _repo = RequestRepository();
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _locationController.text = widget.patient.cityAndDistrict;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // ───────────── التاريخ والوقت ─────────────

  DateTime? get _scheduledAt {
    final d = _selectedDate;
    final t = _selectedTime;
    if (d == null || t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  String _dateLabel(DateTime d) {
    return '${kArabicWeekdays[d.weekday - 1]} · ${d.day} ${kArabicMonths[d.month - 1]} ${d.year}';
  }

  String _timeLabel(TimeOfDay t) {
    final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.hour < 12 ? 'ص' : 'م';
    return '$hour12:$minute $period';
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => _DateWheelDialog(minDate: today, initial: _selectedDate),
    );
    if (picked == null || !mounted) return;

    var timeCleared = false;
    setState(() {
      _selectedDate = picked;
      _dateController.text = _dateLabel(picked);

      // لو اخترتي النهارده والوقت المختار قبل كده عدّى، نمسحه.
      final scheduled = _scheduledAt;
      if (scheduled != null && !scheduled.isAfter(DateTime.now())) {
        _selectedTime = null;
        _timeController.clear();
        timeCleared = true;
      }
    });
    if (timeCleared) _showMessage('الوقت اللي اخترتيه عدّى، اختاري وقت قادم');
  }

  Future<void> _pickTime() async {
    FocusScope.of(context).unfocus();

    final picked = await showDialog<TimeOfDay>(
      context: context,
      builder: (_) =>
          _TimeWheelDialog(initial: _selectedTime, date: _selectedDate),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _selectedTime = picked;
      _timeController.text = _timeLabel(picked);
    });
  }

  // ───────────── Validation ─────────────

  String? _validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) return 'اكتب عنوان الطلب';
    if (value.trim().length < 3) return 'اكتب عنوان أوضح';
    return null;
  }

  String? _validateLocation(String? value) {
    if (value == null || value.trim().isEmpty) return 'اكتب المدينة والمنطقة';
    return null;
  }

  /// السعر اختياري، بس لو اتكتب لازم يكون أكبر من صفر (زي الـ repository).
  String? _validatePrice(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final price = double.tryParse(text);
    if (price == null || price <= 0) return 'السعر لازم يكون أكبر من صفر';
    return null;
  }

  // ───────────── Submit (حفظ بيانات الطلب) ─────────────

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;

    setState(() => _isLoading = true);

    final priceText = _priceController.text.trim();
    final double? suggestedPrice = priceText.isEmpty
        ? null
        : double.tryParse(priceText);

    try {
      await _repo.createPatientRequest(
        patientId: widget.patient.id,
        title: _titleController.text.trim(),
        description: _notesController.text.trim(),
        cityAndDistrict: _locationController.text.trim(),
        suggestedPrice: suggestedPrice,
        // الـ validator ضامن إن التاريخ والوقت مختارين قبل ما نوصل هنا.
        scheduledDate: _selectedDate!,
        scheduledTime: _selectedTime!,
      );

      if (!mounted) return;
      _showMessage('تم نشر طلبك بنجاح');
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => RequestsScreen(patient: widget.patient),
        ),
        (route) => route.isFirst,
      );
    } on PostgrestException {
      _showMessage('حصل خطأ أثناء نشر الطلب، حاول تاني');
    } catch (_) {
      _showMessage('حدث خطأ، حاول مجدداً');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ───────────── ui ─────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: kNavy),
            onPressed: () => Navigator.pop(context),
          ),
          const Expanded(
            child: Text(
              'انشر طلبك',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: kNavy,
              ),
            ),
          ),
          Container(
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
        ],
      ),
    );
  }

  Widget _buildInfoBox() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSelectedBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_outlined, size: 20, color: kBlue),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'قبل قبول الزيارة، يظهر للممرض الشارع أو الحي فقط؛ من غير رقم العمارة أو الشقة.',
              style: TextStyle(fontSize: 12.5, color: kGrey, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField() {
    return _LabeledField(
      label: 'التاريخ',
      child: TextFormField(
        controller: _dateController,
        readOnly: true,
        onTap: _pickDate,
        validator: (_) => _selectedDate == null ? 'اختار التاريخ' : null,
        style: const TextStyle(fontSize: 14, color: kNavy),
        decoration: appInputDecoration('اختار اليوم').copyWith(
          suffixIcon: const Icon(
            Icons.calendar_today_outlined,
            color: kBlue,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildTimeField() {
    return _LabeledField(
      label: 'الوقت',
      child: TextFormField(
        controller: _timeController,
        readOnly: true,
        onTap: _pickTime,
        validator: (_) => _selectedTime == null ? 'اختار الوقت' : null,
        style: const TextStyle(fontSize: 14, color: kNavy),
        decoration: appInputDecoration('اختار الساعة').copyWith(
          suffixIcon: const Icon(
            Icons.access_time_rounded,
            color: kBlue,
            size: 22,
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            label: 'عنوان الطلب',
            hint: 'مثال: غيار جرح بعد عملية',
            controller: _titleController,
            keyboardType: TextInputType.text,
            validator: _validateTitle,
          ),
          const SizedBox(height: 16),
          _LabeledField(
            label: 'السعر المقترح (اختياري)',
            child: TextFormField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: _validatePrice,
              style: const TextStyle(fontSize: 14, color: kNavy),
              decoration: appInputDecoration(
                'مثال: 250',
              ).copyWith(suffixText: 'ج.م'),
            ),
          ),
          const SizedBox(height: 16),
          _buildDateField(),
          const SizedBox(height: 16),
          _buildTimeField(),
          const SizedBox(height: 16),
          AppTextField(
            label: 'الموقع العام',
            hint: 'مثال: أسيوط · شارع الجمهورية',
            controller: _locationController,
            keyboardType: TextInputType.streetAddress,
            validator: _validateLocation,
          ),
          const SizedBox(height: 16),
          _LabeledField(
            label: 'ملاحظات للممرض',
            child: TextFormField(
              controller: _notesController,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              minLines: 3,
              maxLines: 4,
              style: const TextStyle(fontSize: 14, color: kNavy),
              decoration: appInputDecoration('اكتب أي تفاصيل تساعد الممرض'),
            ),
          ),
          const SizedBox(height: 16),
          _buildInfoBox(),
        ],
      ),
    );
  }

  Widget _buildBottom() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      child: PrimaryButton(
        text: 'نشر الطلب',
        isLoading: _isLoading,
        onPressed: _isLoading ? null : _submit,
      ),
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
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                    child: _buildForm(),
                  ),
                ),
                _buildBottom(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// عنوان + حقل (للحقول اللي AppTextField مش بيغطيها: رقم، تاريخ/وقت، ملاحظات متعددة الأسطر).
class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: kNavy,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// نافذة اختيار التاريخ: يوم / شهر / سنة (3 عجلات)
// السنين بتبدأ من السنة الحالية لفوق، ومفيش اختيار لأي يوم عدّى.
// ════════════════════════════════════════════════════════════════════════

class _DateWheelDialog extends StatefulWidget {
  const _DateWheelDialog({required this.minDate, this.initial});

  /// أقل تاريخ مسموح (النهارده الساعة 12 بالليل).
  final DateTime minDate;
  final DateTime? initial;

  @override
  State<_DateWheelDialog> createState() => _DateWheelDialogState();
}

class _DateWheelDialogState extends State<_DateWheelDialog> {
  static const int _yearsCount = 5; // السنة الحالية + 4 سنين قدام

  late final List<int> _years = List.generate(
    _yearsCount,
    (i) => widget.minDate.year + i,
  );

  late int _year;
  late int _month;
  late int _day;

  late FixedExtentScrollController _yearCtrl;
  late FixedExtentScrollController _monthCtrl;
  late FixedExtentScrollController _dayCtrl;

  // بنغيّر الرقم ده كل ما نعمل عجلة جديدة عشان Flutter يبنيها من الأول.
  int _monthEpoch = 0;
  int _dayEpoch = 0;

  DateTime get _min => widget.minDate;

  int _startMonth(int year) => year == _min.year ? _min.month : 1;

  int _startDay(int year, int month) =>
      (year == _min.year && month == _min.month) ? _min.day : 1;

  int _endDay(int year, int month) => DateTime(year, month + 1, 0).day;

  @override
  void initState() {
    super.initState();
    var init = widget.initial ?? _min;
    if (init.isBefore(_min)) init = _min;

    _year = init.year;
    _month = init.month;
    _day = init.day;

    final yearIndex = _years.indexOf(_year);
    _yearCtrl = FixedExtentScrollController(
      initialItem: yearIndex < 0 ? 0 : yearIndex,
    );
    _monthCtrl = FixedExtentScrollController(
      initialItem: _month - _startMonth(_year),
    );
    _dayCtrl = FixedExtentScrollController(
      initialItem: _day - _startDay(_year, _month),
    );
  }

  @override
  void dispose() {
    _yearCtrl.dispose();
    _monthCtrl.dispose();
    _dayCtrl.dispose();
    super.dispose();
  }

  void _resetMonthWheel() {
    final old = _monthCtrl;
    _monthCtrl = FixedExtentScrollController(
      initialItem: _month - _startMonth(_year),
    );
    _monthEpoch++;
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _resetDayWheel() {
    final old = _dayCtrl;
    _dayCtrl = FixedExtentScrollController(
      initialItem: _day - _startDay(_year, _month),
    );
    _dayEpoch++;
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  /// بعد تغيير السنة أو الشهر: نظبط اليوم، ونعيد بناء عجلة الأيام لو المدى اتغيّر.
  void _refreshDays(int oldStart, int oldEnd) {
    final start = _startDay(_year, _month);
    final end = _endDay(_year, _month);
    var changed = start != oldStart || end != oldEnd;
    if (_day < start) {
      _day = start;
      changed = true;
    }
    if (_day > end) {
      _day = end;
      changed = true;
    }
    if (changed) _resetDayWheel();
  }

  void _onYearChanged(int index) {
    final oldStartMonth = _startMonth(_year);
    final oldStartDay = _startDay(_year, _month);
    final oldEndDay = _endDay(_year, _month);

    setState(() {
      _year = _years[index];
      final newStartMonth = _startMonth(_year);
      if (_month < newStartMonth) _month = newStartMonth;
      if (newStartMonth != oldStartMonth) _resetMonthWheel();
      _refreshDays(oldStartDay, oldEndDay);
    });
  }

  void _onMonthChanged(int index) {
    final oldStartDay = _startDay(_year, _month);
    final oldEndDay = _endDay(_year, _month);

    setState(() {
      _month = _startMonth(_year) + index;
      _refreshDays(oldStartDay, oldEndDay);
    });
  }

  void _onDayChanged(int index) {
    setState(() => _day = _startDay(_year, _month) + index);
  }

  @override
  Widget build(BuildContext context) {
    final startMonth = _startMonth(_year);
    final startDay = _startDay(_year, _month);
    final endDay = _endDay(_year, _month);

    final dayLabels = [
      for (var d = startDay; d <= endDay; d++) d.toString().padLeft(2, '0'),
    ];
    final monthLabels = [
      for (var m = startMonth; m <= 12; m++) kArabicMonths[m - 1],
    ];
    final yearLabels = [for (final y in _years) '$y'];

    return _WheelDialogShell(
      title: 'اختار التاريخ',
      onConfirm: () => Navigator.pop(context, DateTime(_year, _month, _day)),
      wheels: [
        Expanded(
          child: _Wheel(
            key: ValueKey('day-$_dayEpoch'),
            controller: _dayCtrl,
            labels: dayLabels,
            selectedIndex: _day - startDay,
            onChanged: _onDayChanged,
          ),
        ),
        Expanded(
          child: _Wheel(
            key: ValueKey('month-$_monthEpoch'),
            controller: _monthCtrl,
            labels: monthLabels,
            selectedIndex: _month - startMonth,
            onChanged: _onMonthChanged,
          ),
        ),
        Expanded(
          child: _Wheel(
            controller: _yearCtrl,
            labels: yearLabels,
            selectedIndex: _years.indexOf(_year),
            onChanged: _onYearChanged,
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// نافذة اختيار الوقت: ساعة / دقيقة / صباحًا أو مساءً (3 عجلات)
// ════════════════════════════════════════════════════════════════════════

class _TimeWheelDialog extends StatefulWidget {
  const _TimeWheelDialog({this.initial, this.date});

  final TimeOfDay? initial;

  /// التاريخ المختار؛ لو هو النهارده بنمنع اختيار وقت عدّى.
  final DateTime? date;

  @override
  State<_TimeWheelDialog> createState() => _TimeWheelDialogState();
}

class _TimeWheelDialogState extends State<_TimeWheelDialog> {
  static final List<String> _hourLabels = [
    for (var h = 1; h <= 12; h++) h.toString().padLeft(2, '0'),
  ];
  static final List<String> _minuteLabels = [
    for (var m = 0; m < 60; m++) m.toString().padLeft(2, '0'),
  ];
  static const List<String> _periodLabels = ['صباحًا', 'مساءً'];

  late int _hour12; // 1..12
  late int _minute; // 0..59
  late bool _isPm;

  late final FixedExtentScrollController _hourCtrl;
  late final FixedExtentScrollController _minuteCtrl;
  late final FixedExtentScrollController _periodCtrl;

  @override
  void initState() {
    super.initState();
    final init = widget.initial ?? TimeOfDay.now();
    _hour12 = init.hour % 12 == 0 ? 12 : init.hour % 12;
    _minute = init.minute;
    _isPm = init.hour >= 12;

    _hourCtrl = FixedExtentScrollController(initialItem: _hour12 - 1);
    _minuteCtrl = FixedExtentScrollController(initialItem: _minute);
    _periodCtrl = FixedExtentScrollController(initialItem: _isPm ? 1 : 0);
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    _periodCtrl.dispose();
    super.dispose();
  }

  TimeOfDay get _time =>
      TimeOfDay(hour: (_hour12 % 12) + (_isPm ? 12 : 0), minute: _minute);

  bool get _isPast {
    final d = widget.date;
    if (d == null) return false;
    final t = _time;
    final picked = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    return !picked.isAfter(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final past = _isPast;

    return _WheelDialogShell(
      title: 'اختار الوقت',
      errorText: past ? 'اختار وقت قادم' : null,
      onConfirm: past ? null : () => Navigator.pop(context, _time),
      wheels: [
        Expanded(
          child: _Wheel(
            controller: _hourCtrl,
            labels: _hourLabels,
            selectedIndex: _hour12 - 1,
            onChanged: (i) => setState(() => _hour12 = i + 1),
          ),
        ),
        Expanded(
          child: _Wheel(
            controller: _minuteCtrl,
            labels: _minuteLabels,
            selectedIndex: _minute,
            onChanged: (i) => setState(() => _minute = i),
          ),
        ),
        Expanded(
          child: _Wheel(
            controller: _periodCtrl,
            labels: _periodLabels,
            selectedIndex: _isPm ? 1 : 0,
            onChanged: (i) => setState(() => _isPm = i == 1),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// مكونات مشتركة للنافذتين
// ════════════════════════════════════════════════════════════════════════

/// شكل النافذة: عنوان + 3 عجلات + أزرار تأكيد وإلغاء.
class _WheelDialogShell extends StatelessWidget {
  const _WheelDialogShell({
    required this.title,
    required this.wheels,
    required this.onConfirm,
    this.errorText,
  });

  final String title;
  final List<Widget> wheels;
  final VoidCallback? onConfirm;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: kNavy,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(height: 190, child: Row(children: wheels)),
            SizedBox(
              height: 22,
              child: errorText == null
                  ? null
                  : Center(
                      child: Text(
                        errorText!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFD64545),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: onConfirm,
                  child: Text(
                    'تأكيد',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: onConfirm == null
                          ? kBlue.withValues(alpha: 0.4)
                          : kBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: kGrey,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// عجلة واحدة (يوم / شهر / سنة / ساعة ...) بنفس ستايل الصورة:
/// خطين أزرق فوق وتحت العنصر المختار، والعنصر المختار أكبر وبلون كحلي.
class _Wheel extends StatelessWidget {
  const _Wheel({
    super.key,
    required this.controller,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final FixedExtentScrollController controller;
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return CupertinoPicker(
      scrollController: controller,
      itemExtent: 44,
      squeeze: 1.1,
      diameterRatio: 1.6,
      selectionOverlay: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: const BoxDecoration(
          border: Border.symmetric(
            horizontal: BorderSide(color: kBlue, width: 1.5),
          ),
        ),
      ),
      onSelectedItemChanged: onChanged,
      children: [
        for (var i = 0; i < labels.length; i++)
          Center(
            child: Text(
              labels[i],
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: i == selectedIndex ? 18 : 15,
                fontWeight: i == selectedIndex
                    ? FontWeight.w800
                    : FontWeight.w500,
                color: i == selectedIndex ? kNavy : kGrey,
              ),
            ),
          ),
      ],
    );
  }
}
