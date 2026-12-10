import 'package:home_nursing_platform/features/nurse_services/models/services_model.dart'
    show ServiceNurse;

/// حالات الطلب:
/// open → in_progress (بعد قبول عرض) → arrived (بعد كود الوصول) → completed
/// ويتلغي (cancelled) قبل وصول الممرض.
///
/// الحجز المباشر لخدمة ممرض معيّن بيبدأ بـ:
/// pending_nurse (في انتظار رد الممرض) → in_progress (الممرض قبل)
/// أو cancelled (الممرض رفض)، وبعدها بيكمل نفس المسار (arrived → completed).
enum RequestStatus {
  open('open'),
  pendingNurse('pending_nurse'),
  inProgress('in_progress'),
  arrived('arrived'),
  completed('completed'),
  cancelled('cancelled');

  const RequestStatus(this.value);

  /// القيمة المخزنة في الداتابيز
  final String value;

  static RequestStatus fromValue(String? value) => RequestStatus.values
      .firstWhere((s) => s.value == value, orElse: () => RequestStatus.open);
}

/// رد الممرض على حجز مباشر.
enum DirectRequestAction {
  accept('accept'),
  reject('reject');

  const DirectRequestAction(this.value);

  /// القيمة اللي بتتبعت للسيرفر.
  final String value;
}

/// طلب خدمة من مريض (اتسمّى PatientRequest عشان ميتلخبطش مع أي Request تاني).
class PatientRequest {
  const PatientRequest({
    required this.id,
    required this.patientId,
    required this.title,
    required this.description,
    required this.cityAndDistrict,
    required this.status,
    required this.createdAt,
    this.suggestedPrice,
    this.scheduledAt,
    this.detailedAddress,
    this.nurseId,
    this.serviceId,
    this.nurse,
  });

  final String id;
  final String patientId;

  /// مثال: غيّار جرح بعد عملية
  final String title;

  /// فاضي ('') لو المريض مكتبش تفاصيل
  final String description;
  final String cityAndDistrict;
  final RequestStatus status;
  final DateTime createdAt;

  /// السعر اللي المريض اقترحه (اختياري، null لو مدخلهوش).
  /// في الحجز المباشر بيتاخد من سعر الخدمة.
  final double? suggestedPrice;

  /// الموعد المطلوب (تاريخ + وقت). إجباري في الطلبات الجديدة،
  /// بس nullable عشان الطلبات القديمة اللي اتعملت قبل الحقلين دول.
  /// ده توقيت محلي زي ما المريض دخله (مش UTC)، فمفيش toLocal().
  final DateTime? scheduledAt;

  /// العنوان التفصيلي (شارع، عمارة، شقة). المريض بيضيفه بعد قبول عرض،
  /// فهو null لحد ما يتكتب.
  final String? detailedAddress;

  /// الممرض المرتبط بالطلب. في الحجز المباشر بيتحدد من أول لحظة،
  /// وفي الطلب المفتوح بيتحدد بعد قبول عرض (لو الداتابيز بتخزنه).
  final String? nurseId;

  /// الخدمة اللي اتحجزت. موجودة في الحجز المباشر بس (null في الطلب المفتوح).
  final String? serviceId;

  /// بيانات الممرض لو الـ query جابتها (embed `nurses`)، زي نتيجة
  /// مشاركة العنوان في الحجز المباشر. غير كده بتبقى null.
  final ServiceNurse? nurse;

  /// حجز مباشر لخدمة ممرض معيّن (مش طلب مفتوح بعروض).
  bool get isDirectBooking => serviceId != null;

  /// في انتظار رد الممرض على الحجز المباشر.
  bool get isAwaitingNurse => status == RequestStatus.pendingNurse;

  /// الإلغاء مسموح قبل وصول الممرض بس
  bool get canCancel =>
      status == RequestStatus.open || status == RequestStatus.inProgress;

  /// إنهاء الطلب مسموح بعد قبول عرض (التنفيذ) أو الوصول
  bool get canComplete =>
      status == RequestStatus.inProgress || status == RequestStatus.arrived;

  /// إضافة/تعديل العنوان التفصيلي مسموح بس بعد قبول العرض (in_progress).
  bool get canAddDetailedAddress => status == RequestStatus.inProgress;

  /// date: 'YYYY-MM-DD'، time: 'HH:MM' أو 'HH:MM:SS' (زي ما Postgres بيرجّعهم).
  static DateTime? _parseSchedule(String? date, String? time) {
    if (date == null) return null;
    final d = DateTime.tryParse(date);
    if (d == null) return null;

    final parts = time?.split(':') ?? const <String>[];
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return DateTime(d.year, d.month, d.day, hour, minute);
  }

  /// نص فاضي أو مسافات بس = مفيش عنوان (null).
  static String? _parseAddress(String? raw) {
    final text = raw?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  factory PatientRequest.fromJson(Map<String, dynamic> json) => PatientRequest(
    id: json['id'].toString(),
    patientId: json['patient_id'] as String,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    cityAndDistrict: json['city_and_district'] as String,
    status: RequestStatus.fromValue(json['status'] as String?),
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    suggestedPrice: (json['suggested_price'] as num?)?.toDouble(),
    scheduledAt: _parseSchedule(
      json['scheduled_date'] as String?,
      json['scheduled_time'] as String?,
    ),
    detailedAddress: _parseAddress(json['detailed_address'] as String?),
    nurseId: json['nurse_id']?.toString(),
    serviceId: json['service_id']?.toString(),
    nurse: json['nurses'] is Map<String, dynamic>
        ? ServiceNurse.fromJson(json['nurses'] as Map<String, dynamic>)
        : null,
  );
}
