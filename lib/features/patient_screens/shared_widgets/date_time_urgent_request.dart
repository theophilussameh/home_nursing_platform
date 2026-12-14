import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/colors/colors.dart';

/// بتطلع من تحت: خطوة للتاريخ وخطوة للوقت، وترجّع DateTime (أو null لو اتقفلت).
Future<DateTime?> showScheduleSheet(BuildContext context) {
  return showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _ScheduleSheet(),
  );
}

class _ScheduleSheet extends StatefulWidget {
  const _ScheduleSheet();

  @override
  State<_ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState extends State<_ScheduleSheet> {
  static const _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  late final DateTime _now;
  late final DateTime _today;

  bool _timeStep = false;

  // التاريخ
  late int _year;
  late int _month;
  late int _day;

  // الوقت
  late int _hour12; // 1..12
  late int _minuteIdx; // كل 5 دقايق: 0..11
  late bool _pm;

  late final FixedExtentScrollController _dayC;
  late final FixedExtentScrollController _monthC;
  late final FixedExtentScrollController _yearC;
  late final FixedExtentScrollController _hourC;
  late final FixedExtentScrollController _minC;
  late final FixedExtentScrollController _periodC;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _today = DateTime(_now.year, _now.month, _now.day);
    _year = _now.year;
    _month = _now.month;
    _day = _now.day;

    // أقرب 5 دقايق جاية
    final t = DateTime(_now.year, _now.month, _now.day, _now.hour,
        (_now.minute ~/ 5 + 1) * 5);
    _hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    _minuteIdx = t.minute ~/ 5;
    _pm = t.hour >= 12;

    _dayC = FixedExtentScrollController(initialItem: _day - 1);
    _monthC = FixedExtentScrollController(initialItem: _month - 1);
    _yearC = FixedExtentScrollController();
    _hourC = FixedExtentScrollController(initialItem: _hour12 - 1);
    _minC = FixedExtentScrollController(initialItem: _minuteIdx);
    _periodC = FixedExtentScrollController(initialItem: _pm ? 1 : 0);
  }

  @override
  void dispose() {
    _dayC.dispose();
    _monthC.dispose();
    _yearC.dispose();
    _hourC.dispose();
    _minC.dispose();
    _periodC.dispose();
    super.dispose();
  }

  // ───────────── Data ─────────────

  int get _daysInMonth => DateTime(_year, _month + 1, 0).day;

  DateTime get _date => DateTime(_year, _month, _day);

  DateTime get _result {
    final h = (_hour12 % 12) + (_pm ? 12 : 0);
    return DateTime(_year, _month, _day, h, _minuteIdx * 5);
  }

  bool get _datePast => _date.isBefore(_today);
  bool get _timePast => _result.isBefore(_now);

  void _fixDayAfterChange() {
    final max = _daysInMonth;
    if (_day > max) {
      _day = max;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_dayC.hasClients) _dayC.jumpToItem(max - 1);
      });
    }
  }

  // ───────────── ui ─────────────

  Widget _wheel({
    required FixedExtentScrollController controller,
    required List<String> items,
    required ValueChanged<int> onChanged,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: SizedBox(
          height: 160,
          child: CupertinoPicker(
            scrollController: controller,
            itemExtent: 44,
            diameterRatio: 1.6,
            useMagnifier: true,
            magnification: 1.1,
            selectionOverlay: Container(
              decoration: const BoxDecoration(
                border: Border.symmetric(
                  horizontal: BorderSide(color: kBlue, width: 1.5),
                ),
              ),
            ),
            onSelectedItemChanged: onChanged,
            children: [
              for (final s in items)
                Center(
                  child: Text(
                    s,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: kNavy,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateWheels() {
    return Row(
      children: [
        _wheel(
          controller: _dayC,
          items: [for (var i = 1; i <= _daysInMonth; i++) '$i'],
          onChanged: (i) => setState(() => _day = i + 1),
        ),
        _wheel(
          controller: _monthC,
          items: _months,
          onChanged: (i) => setState(() {
            _month = i + 1;
            _fixDayAfterChange();
          }),
        ),
        _wheel(
          controller: _yearC,
          items: ['${_now.year}', '${_now.year + 1}'],
          onChanged: (i) => setState(() {
            _year = _now.year + i;
            _fixDayAfterChange();
          }),
        ),
      ],
    );
  }

  Widget _timeWheels() {
    return Row(
      children: [
        _wheel(
          controller: _hourC,
          items: [for (var i = 1; i <= 12; i++) '$i'],
          onChanged: (i) => setState(() => _hour12 = i + 1),
        ),
        _wheel(
          controller: _minC,
          items: [for (var i = 0; i < 12; i++) (i * 5).toString().padLeft(2, '0')],
          onChanged: (i) => setState(() => _minuteIdx = i),
        ),
        _wheel(
          controller: _periodC,
          items: const ['ص', 'م'],
          onChanged: (i) => setState(() => _pm = i == 1),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final past = _timeStep ? _timePast : _datePast;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: kBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _timeStep ? 'اختار الوقت' : 'اختار التاريخ',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: kNavy,
              ),
            ),
            const SizedBox(height: 12),
            _timeStep ? _timeWheels() : _dateWheels(),
            SizedBox(
              height: 22,
              child: past
                  ? Center(
                child: Text(
                  _timeStep
                      ? 'الوقت ده فات، اختاري وقت لاحق.'
                      : 'التاريخ ده فات، اختاري تاريخ لاحق.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFFD64545),
                  ),
                ),
              )
                  : null,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: past
                      ? null
                      : () {
                    if (_timeStep) {
                      Navigator.pop(context, _result);
                    } else {
                      setState(() => _timeStep = true);
                    }
                  },
                  child: Text(
                    _timeStep ? 'تأكيد' : 'التالي',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: past ? kGrey : kBlue,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    if (_timeStep) {
                      setState(() => _timeStep = false);
                    } else {
                      Navigator.pop(context);
                    }
                  },
                  child: Text(
                    _timeStep ? 'رجوع' : 'إلغاء',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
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