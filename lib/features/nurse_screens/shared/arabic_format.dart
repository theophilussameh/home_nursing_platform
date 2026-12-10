/// دوال مساعدة لتنسيق الأرقام والتواريخ بالعربي.
/// من غير أي packages خارجية (مفيش intl).

const _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

const _weekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

/// أيام الأسبوع بالعربي، الاثنين أول يوم (زي DateTime.weekday - 1).
const List<String> arabicWeekdays = _weekdays;

const _months = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

// ───────────────────────── الأرقام ─────────────────────────

/// "123" -> "١٢٣" (بيحوّل الأرقام الإنجليزي لعربي ويسيب باقي الحروف زي ما هي).
String toArabicDigits(String input) {
  final buffer = StringBuffer();
  for (final ch in input.split('')) {
    final code = ch.codeUnitAt(0);
    if (code >= 48 && code <= 57) {
      buffer.write(_arabicDigits[code - 48]);
    } else {
      buffer.write(ch);
    }
  }
  return buffer.toString();
}

/// "١٢٣" -> "123" (عكس اللي فوق، عشان نقدر نعمل parse لمدخلات المستخدم).
String fromArabicDigits(String input) {
  final buffer = StringBuffer();
  for (final ch in input.split('')) {
    final index = _arabicDigits.indexOf(ch);
    buffer.write(index == -1 ? ch : index.toString());
  }
  return buffer.toString();
}

/// رقم بصيغة عربي مع فاصل آلاف: 1500 -> "١٬٥٠٠"، و 99.5 -> "٩٩٫٥".
String arabicNumber(num value) {
  final isWhole = value == value.roundToDouble();
  final text = isWhole ? value.round().toString() : value.toStringAsFixed(2);

  final parts = text.split('.');
  var intPart = parts[0];
  final negative = intPart.startsWith('-');
  if (negative) intPart = intPart.substring(1);

  final grouped = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) grouped.write(',');
    grouped.write(intPart[i]);
  }

  var result = grouped.toString();
  if (parts.length > 1) {
    // شيل الأصفار الزايدة من الكسور (99.50 -> 99.5)
    final decimals = parts[1].replaceFirst(RegExp(r'0+$'), '');
    if (decimals.isNotEmpty) result = '$result.$decimals';
  }
  if (negative) result = '-$result';

  return toArabicDigits(result).replaceAll(',', '٬').replaceAll('.', '٫');
}

// ───────────────────────── الوقت والتاريخ ─────────────────────────

String _two(int n) => n.toString().padLeft(2, '0');

/// "٥:٣٠ م" من ساعة (٠-٢٣) ودقيقة. بتتستخدم مع TimeOfDay كمان:
/// formatClock(t.hour, t.minute)
String formatClock(int hour, int minute) {
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  final suffix = hour < 12 ? 'ص' : 'م';
  return toArabicDigits('$h12:${_two(minute)}') + ' $suffix';
}

String _formatTime(DateTime dt) => formatClock(dt.hour, dt.minute);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "النهارده" / "بكره" / "الجمعة ١٢ ديسمبر"
String _dayLabel(DateTime dt) {
  final now = DateTime.now();
  if (_sameDay(dt, now)) return 'النهارده';
  if (_sameDay(dt, now.add(const Duration(days: 1)))) return 'بكره';
  return '${_weekdays[dt.weekday - 1]} '
      '${toArabicDigits(dt.day.toString())} ${_months[dt.month - 1]}';
}

/// صيغة مختصرة للكروت:
/// "النهارده · ٥:٣٠ م" أو "بكره · ٥:٣٠ م - ٧:٠٠ م"
String formatSchedule(DateTime start, DateTime? end) {
  final s = start.toLocal();
  if (end == null) return '${_dayLabel(s)} · ${_formatTime(s)}';

  final e = end.toLocal();
  if (_sameDay(s, e)) {
    return '${_dayLabel(s)} · ${_formatTime(s)} - ${_formatTime(e)}';
  }
  return '${_dayLabel(s)} ${_formatTime(s)} - ${_dayLabel(e)} ${_formatTime(e)}';
}

/// صيغة مفصّلة لصفحة التفاصيل (فيها السنة):
/// "الجمعة ١٢ ديسمبر ٢٠٢٦ · من ٥:٣٠ م إلى ٧:٠٠ م"
String formatScheduleLong(DateTime start, DateTime? end) {
  final s = start.toLocal();
  final date =
      '${_weekdays[s.weekday - 1]} ${toArabicDigits(s.day.toString())} '
      '${_months[s.month - 1]} ${toArabicDigits(s.year.toString())}';

  if (end == null) return '$date · ${_formatTime(s)}';

  final e = end.toLocal();
  if (_sameDay(s, e)) {
    return '$date · من ${_formatTime(s)} إلى ${_formatTime(e)}';
  }
  return '$date ${_formatTime(s)} ← ${_dayLabel(e)} ${_formatTime(e)}';
}

/// اختيار الصيغة الصح للعدد في العربي (مفرد / مثنى / جمع / تمييز).
String _unit(int n, String one, String two, String few, String many) {
  if (n == 1) return one;
  if (n == 2) return two;
  if (n >= 3 && n <= 10) return '${toArabicDigits('$n')} $few';
  return '${toArabicDigits('$n')} $many';
}

/// "الآن" / "منذ ٥ دقائق" / "منذ ساعتين" / "منذ ٣ أيام" ...
String timeAgo(DateTime dt) {
  final diff = DateTime.now().difference(dt);

  if (diff.inSeconds < 60) return 'الآن';

  if (diff.inMinutes < 60) {
    return 'منذ ${_unit(diff.inMinutes, 'دقيقة', 'دقيقتين', 'دقائق', 'دقيقة')}';
  }
  if (diff.inHours < 24) {
    return 'منذ ${_unit(diff.inHours, 'ساعة', 'ساعتين', 'ساعات', 'ساعة')}';
  }
  if (diff.inDays < 30) {
    return 'منذ ${_unit(diff.inDays, 'يوم', 'يومين', 'أيام', 'يوم')}';
  }
  if (diff.inDays < 365) {
    final months = diff.inDays ~/ 30;
    return 'منذ ${_unit(months, 'شهر', 'شهرين', 'شهور', 'شهر')}';
  }
  final years = diff.inDays ~/ 365;
  return 'منذ ${_unit(years, 'سنة', 'سنتين', 'سنين', 'سنة')}';
}