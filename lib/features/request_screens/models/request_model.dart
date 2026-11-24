/// طلب خدمة من مريض (اتسمّى PatientRequest عشان ميتلخبطش مع أي Request تاني).
class PatientRequest {
  const PatientRequest({
    required this.id,
    required this.patientId,
    required this.title,
    this.description,
    required this.cityAndDistrict,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String patientId;

  /// مثال: غيّار جرح بعد عملية
  final String title;
  final String? description;
  final String cityAndDistrict;

  /// القيمة الافتراضية عند الإنشاء: 'open'
  final String status;
  final DateTime createdAt;

  factory PatientRequest.fromJson(Map<String, dynamic> json) => PatientRequest(
        id: json['id'].toString(),
        patientId: json['patient_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        cityAndDistrict: json['city_and_district'] as String,
        status: json['status'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
