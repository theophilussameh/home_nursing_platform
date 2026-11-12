class Patient {
  const Patient({
    required this.id,
    required this.fullName,
    required this.cityAndDistrict,
    required this.phoneNumber,
    required this.email,
  });

  /// نفس الـ ID بتاع المستخدم في auth.users
  final String id;
  final String fullName;

  /// مثال: أسيوط - شارع الجمهورية
  final String cityAndDistrict;
  final String phoneNumber;
  final String email;

  factory Patient.fromJson(Map<String, dynamic> json) => Patient(
        id: json['id'] as String,
        fullName: json['full_name'] as String,
        cityAndDistrict: json['city_and_district'] as String,
        phoneNumber: json['phone_number'] as String,
        email: json['email'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'city_and_district': cityAndDistrict,
        'phone_number': phoneNumber,
        'email': email,
      };
}
