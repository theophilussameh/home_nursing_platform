/// موديل كارت الحجز المباشر اللي جاي للممرض (طلب زيارة لخدمة من خدماته).
///
/// الـ [id] هو رقم الطلب (requests.id)، وهو اللي بيتبعت لـ
/// RequestRepository.respondToDirectRequest و markNurseArrived.
///
/// الـ JSON جاي من الدالة get_incoming_direct_requests بالمفاتيح دي:
/// id, status, patient_name, service_name, address, price, full_address, is_new.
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
    this.isAccepted = false,
  });

  final String id;
  final String patientName;
  final String? patientImageUrl;

  /// اسم الخدمة المطلوبة (مثال: غيار جروح منزلي).
  final String serviceName;

  /// العنوان بشكل مختصر (مثال: أسيوط • شارع الجمهورية).
  final String address;

  /// العنوان بالتفصيل (بيظهر في شاشة تفاصيل الزيارة).
  /// بيبقى null لحد ما الممرض يقبل والمريض يشارك عنوانه.
  final String? fullAddress;

  /// إحداثيات الموقع (لفتح الخريطة). مش موجودة في جدول الطلبات حاليًا.
  final double? latitude;
  final double? longitude;

  final num price;

  /// بيظهر شيبس "طلب جديد".
  final bool isNew;

  /// الممرض قبل الحجز (الطلب in_progress) وفي انتظار تأكيد الوصول بالكود.
  final bool isAccepted;

  factory ServiceOffer.fromJson(Map<String, dynamic> json) {
    final priceRaw = json['price'];
    return ServiceOffer(
      id: json['id'].toString(),
      patientName: (json['patient_name'] as String?) ?? 'مريض',
      patientImageUrl: json['patient_image_url'] as String?,
      serviceName: (json['service_name'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      price: priceRaw == null ? 0 : num.parse(priceRaw.toString()),
      fullAddress: json['full_address'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isNew: (json['is_new'] as bool?) ?? true,
      isAccepted: json['status'] == 'in_progress',
    );
  }
}
