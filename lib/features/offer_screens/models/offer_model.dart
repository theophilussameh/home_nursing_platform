import 'package:home_nursing_platform/features/request_screens/models/request_model.dart';

enum OfferStatus {
  pending('pending'),
  accepted('accepted'),
  rejected('rejected');

  const OfferStatus(this.value);

  /// القيمة المخزنة في الداتابيز
  final String value;

  static OfferStatus fromValue(String? value) => OfferStatus.values.firstWhere(
    (s) => s.value == value,
    orElse: () => OfferStatus.pending,
  );
}

/// بيانات الممرض المرفقة مع العرض (الحقول العامة بس).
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

  /// موجودين في نتيجة createOffer / acceptOffer بس
  final String? requestId;
  final String? nurseId;

  final double price;
  final DateTime arrivalTime;
  final OfferStatus status;
  final DateTime createdAt;

  /// موجود في نتيجة getOffersForRequest بس
  final OfferNurse? nurse;

  bool get isPending => status == OfferStatus.pending;
  bool get isAccepted => status == OfferStatus.accepted;

  factory Offer.fromJson(Map<String, dynamic> json) {
    final nurseJson = json['nurses'] as Map<String, dynamic>?;
    return Offer(
      id: json['id'].toString(),
      requestId: json['request_id']?.toString(),
      nurseId: json['nurse_id'] as String?,
      price: (json['price'] as num).toDouble(),
      arrivalTime: DateTime.parse(json['arrival_time'] as String).toLocal(),
      status: OfferStatus.fromValue(json['status'] as String?),
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      nurse: nurseJson == null ? null : OfferNurse.fromJson(nurseJson),
    );
  }
}

/// نتيجة قبول عرض: العرض المقبول + الطلب بعد تحديثه + كود الوصول.
class AcceptOfferResult {
  const AcceptOfferResult({
    required this.offer,
    required this.request,
    required this.arrivalCode,
  });

  final Offer offer;
  final PatientRequest request;

  /// 4 أرقام: المريض يقولها للممرض لما يوصل
  final String arrivalCode;

  factory AcceptOfferResult.fromJson(Map<String, dynamic> json) =>
      AcceptOfferResult(
        offer: Offer.fromJson(json['offer'] as Map<String, dynamic>),
        request: PatientRequest.fromJson(
          json['request'] as Map<String, dynamic>,
        ),
        arrivalCode: json['arrival_code'] as String,
      );
}
