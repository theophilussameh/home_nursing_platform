import 'dart:typed_data';

class Nurse {
  const Nurse({
    required this.id,
    required this.fullName,
    required this.age,
    required this.gender,
    required this.city,
    required this.district,
    required this.phoneNumber,
    required this.email,
    this.nationalIdCardUrl,
    this.syndicateCardUrl,
    this.status = 'pending',
    this.rejectionReason,
  });

  final String id;
  final String fullName;
  final int age;
  final String gender;
  final String city;
  final String district;
  final String phoneNumber;
  final String email;

  /// بتتملى بعد رفع المستندات
  final String? nationalIdCardUrl;
  final String? syndicateCardUrl;

  /// الافتراضي 'pending' لحد ما الأدمن يراجع الحساب
  final String status;
  final String? rejectionReason;

  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isPending => !isApproved && !isRejected;

  factory Nurse.fromJson(Map<String, dynamic> json) => Nurse(
    id: json['id'] as String,
    fullName: json['full_name'] as String,
    age: json['age'] as int,
    gender: json['gender'] as String,
    city: json['city'] as String,
    district: json['district'] as String,
    phoneNumber: json['phone_number'] as String,
    email: json['email'] as String,
    nationalIdCardUrl: json['national_id_card_url'] as String?,
    syndicateCardUrl: json['syndicate_card_url'] as String?,
    status: json['status'] as String? ?? 'pending',
    rejectionReason: json['rejection_reason'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'full_name': fullName,
    'age': age,
    'gender': gender,
    'city': city,
    'district': district,
    'phone_number': phoneNumber,
    'email': email,
    'national_id_card_url': nationalIdCardUrl,
    'syndicate_card_url': syndicateCardUrl,
    'status': status,
  };

  Nurse copyWith({String? nationalIdCardUrl, String? syndicateCardUrl}) =>
      Nurse(
        id: id,
        fullName: fullName,
        age: age,
        gender: gender,
        city: city,
        district: district,
        phoneNumber: phoneNumber,
        email: email,
        nationalIdCardUrl: nationalIdCardUrl ?? this.nationalIdCardUrl,
        syndicateCardUrl: syndicateCardUrl ?? this.syndicateCardUrl,
        status: status,
        rejectionReason: rejectionReason,
      );
}

/// نتيجة getNurseStatus: ٣ حقول بس، فمش محتاجين Nurse كامل.
class NurseStatusInfo {
  const NurseStatusInfo({
    required this.status,
    required this.fullName,
    this.rejectionReason,
  });

  final String status;
  final String fullName;
  final String? rejectionReason;

  factory NurseStatusInfo.fromJson(Map<String, dynamic> json) =>
      NurseStatusInfo(
        status: json['status'] as String,
        fullName: json['full_name'] as String,
        rejectionReason: json['rejection_reason'] as String?,
      );
}

/// ملف مرفوع (صورة) في الذاكرة
class DocumentFile {
  const DocumentFile({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;
}
