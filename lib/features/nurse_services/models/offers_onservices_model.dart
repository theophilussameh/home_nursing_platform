/// موديل كارت عرض/طلب الخدمة.
///
/// TODO: أسماء الأعمدة في [ServiceOffer.fromJson] افتراضية، لازم تتطابق مع
/// جدول الطلبات الحقيقي لما الزميل بتاع الداتا بيز يأكدها.
class ServiceOffer {
  const ServiceOffer({
    required this.id,
    required this.patientName,
    required this.serviceName,
    required this.address,
    required this.price,
    this.patientImageUrl,
    this.fullAddress,
    this.latitude,
    this.longitude,
    this.isNew = true,
  });

  final String id;
  final String patientName;
  final String? patientImageUrl;

  /// اسم الخدمة المطلوبة (مثال: غيار جروح منزلي).
  final String serviceName;

  /// العنوان بشكل مختصر (مثال: أسيوط • شارع الجمهورية).
  final String address;

  /// العنوان بالتفصيل (بيظهر في شاشة تفاصيل الزيارة).
  final String? fullAddress;

  /// إحداثيات الموقع (لفتح الخريطة).
  final double? latitude;
  final double? longitude;

  final num price;

  /// بيظهر شيبس "طلب جديد".
  final bool isNew;

  factory ServiceOffer.fromJson(Map<String, dynamic> json) {
    return ServiceOffer(
      id: json['id'] as String,
      patientName: json['patient_name'] as String,
      patientImageUrl: json['patient_image_url'] as String?,
      serviceName: json['service_name'] as String,
      address: json['address'] as String,
      price: num.parse(json['price'].toString()),
      fullAddress: json['full_address'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isNew: (json['is_new'] as bool?) ?? true,
    );
  }
}