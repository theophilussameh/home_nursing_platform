/// بيانات الممرض المرفقة مع العرض (الحقول اللي بنعملها select بس).
class OfferNurse {
  const OfferNurse({
    required this.id,
    required this.fullName,
    required this.phoneNumber,
    required this.city,
    required this.district,
  });

  final String id;
  final String fullName;
  final String phoneNumber;
  final String city;
  final String district;

  factory OfferNurse.fromJson(Map<String, dynamic> json) => OfferNurse(
        id: json['id'] as String,
        fullName: json['full_name'] as String,
        phoneNumber: json['phone_number'] as String,
        city: json['city'] as String,
        district: json['district'] as String,
      );
}

class Offer {
  const Offer({
    required this.id,
    this.requestId,
    this.nurseId,
    required this.price,
    required this.arrivalTime,
    required this.status,
    required this.createdAt,
    this.nurse,
  });

  final String id;

  /// موجودين في نتيجة createOffer بس
  final String? requestId;
  final String? nurseId;

  final double price;
  final DateTime arrivalTime;

  /// الافتراضي عند الإنشاء: 'pending'
  final String status;
  final DateTime createdAt;

  /// موجود في نتيجة getOffersForRequest بس (join مع جدول nurses)
  final OfferNurse? nurse;

  factory Offer.fromJson(Map<String, dynamic> json) {
    final nurseJson = json['nurses'] as Map<String, dynamic>?;
    return Offer(
      id: json['id'].toString(),
      requestId: json['request_id']?.toString(),
      nurseId: json['nurse_id'] as String?,
      price: (json['price'] as num).toDouble(),
      arrivalTime: DateTime.parse(json['arrival_time'] as String),
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      nurse: nurseJson == null ? null : OfferNurse.fromJson(nurseJson),
    );
  }
}
