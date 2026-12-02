/// دوال وثوابت تنسيق مشتركة بين شاشات الطلبات والعروض ونشر الطلب.

const kArabicMonths = [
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

// DateTime.weekday: 1 = الاثنين ... 7 = الأحد
const kArabicWeekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

/// مثال: اليوم، 5:00 م  /  بكرة، 9:30 ص  /  الخميس 8 أكتوبر، 5:00 م
String formatDayAndTime(DateTime dateTime) {
  final d = dateTime.toLocal();
  final now = DateTime.now();

  // بنقارن بتواريخ UTC عشان فرق التوقيت الصيفي ما يبوّظش حساب الأيام.
  final diffDays = DateTime.utc(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;

  final dayText = diffDays == 0
      ? 'اليوم'
      : diffDays == 1
      ? 'بكرة'
      : '${kArabicWeekdays[d.weekday - 1]} ${d.day} ${kArabicMonths[d.month - 1]}';

  final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  final period = d.hour < 12 ? 'ص' : 'م';
  return '$dayText، $hour12:$minute $period';
}

/// مثال: 250 ج.م  /  250.50 ج.م
String formatPrice(double price) {
  final text = price % 1 == 0
      ? price.toInt().toString()
      : price.toStringAsFixed(2);
  return '$text ج.م';
}
