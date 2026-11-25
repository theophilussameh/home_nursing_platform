/// حالات الطلب:
/// open → in_progress (بعد قبول عرض) → arrived (بعد كود الوصول) → completed
/// ويتلغي (cancelled) قبل وصول الممرض.
enum RequestStatus {
  open('open'),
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

  /// الإلغاء مسموح قبل وصول الممرض بس
  bool get canCancel =>
      status == RequestStatus.open || status == RequestStatus.inProgress;

  /// إنهاء الطلب مسموح بعد قبول عرض (التنفيذ) أو الوصول
  bool get canComplete =>
      status == RequestStatus.inProgress || status == RequestStatus.arrived;

  factory PatientRequest.fromJson(Map<String, dynamic> json) => PatientRequest(
    id: json['id'].toString(),
    patientId: json['patient_id'] as String,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    cityAndDistrict: json['city_and_district'] as String,
    status: RequestStatus.fromValue(json['status'] as String?),
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
  );
}
