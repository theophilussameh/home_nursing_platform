import 'package:flutter/material.dart';

/// المراكز المتاحة (نفس قيم الـ enum `assiut_area` في الداتا بيز بالظبط).
const assiutAreas = [
  'حي شرق أسيوط',
  'حي غرب أسيوط',
  'مركز أسيوط',
  'ديروط',
  'القوصية',
  'منفلوط',
  'أبنوب',
  'الفتح',
  'ساحل سليم',
  'البداري',
  'صدفا',
  'أبو تيج',
  'الغنايم',
  'أسيوط الجديدة',
];

// ═══ [جديد] ═══════════════════════════════════════════════════════════
/// قيمة "كل المناطق" في فلتر التصفح (مش موجودة في الـ enum في الداتا بيز،
/// فبتتجاهل وقت الفلترة).
const kAllAreas = 'الكل';

// ═══ [جديد] ═══════════════════════════════════════════════════════════
/// بيانات الممرض المرفقة مع الخدمة (حقول عامة بس).
/// الحقول بتختلف حسب الـ query:
///  • التصفح (browse): id, full_name, gender, city, district, status
///  • التفاصيل (details): id, full_name, gender, phone_number, city, district
/// عشان كده phoneNumber و status و gender اختيارية.
/// (اتسمّى ServiceNurse عشان ميتلخبطش مع OfferNurse في offer_model.dart)
class ServiceNurse {
  const ServiceNurse({
    required this.id,
    required this.fullName,
    this.gender,
    this.phoneNumber,
    this.city = '',
    this.district = '',
    this.status,
  });

  final String id;
  final String fullName;
  final String? gender;

  /// موجود في نتيجة تفاصيل الخدمة بس.
  final String? phoneNumber;
  final String city;
  final String district;

  /// موجود في نتيجة التصفح بس (approved دايمًا لأن الفلتر بيضمن كده).
  final String? status;

  bool get isApproved => status == 'approved';

  factory ServiceNurse.fromJson(Map<String, dynamic> json) => ServiceNurse(
    id: json['id'].toString(),
    fullName: (json['full_name'] as String?) ?? '',
    gender: json['gender'] as String?,
    phoneNumber: json['phone_number'] as String?,
    city: (json['city'] as String?) ?? '',
    district: (json['district'] as String?) ?? '',
    status: json['status'] as String?,
  );
}

/// موديل الخدمة. أسماء الحقول متطابقة مع جدول `nurse_services`:
/// id, nurse_id, title, price, description, tools, area,
/// available_from, available_to, excluded_days, is_active.
class NurseService {
  const NurseService({
    required this.id,
    this.nurseId,
    required this.title,
    required this.price,
    this.description = '',
    this.tools = '',
    required this.area,
    required this.availableFrom,
    required this.availableTo,
    this.excludedDays = const [],
    this.isActive = true,
    this.nurse, // [جديد]
    this.createdAt, // [جديد]
  });

  final String id;
  final String? nurseId;
  final String title;
  final num price;
  final String description;
  final String tools;
  final String area;
  final TimeOfDay availableFrom;
  final TimeOfDay availableTo;
  final List<String> excludedDays;
  final bool isActive;

  /// [جديد] بيانات الممرض صاحب الخدمة. موجودة في نتيجة التصفح والتفاصيل بس
  /// (null في نتيجة "خدماتي" وبعد الإضافة/التعديل).
  final ServiceNurse? nurse;

  /// [جديد] وقت إنشاء الخدمة (null لو الـ query ما جابهوش).
  final DateTime? createdAt;

  /// من صف الداتا بيز.
  factory NurseService.fromJson(Map<String, dynamic> json) {
    final nurseJson = json['nurses']; // [جديد] الـ embed بتاع الممرض
    final createdAtRaw = json['created_at'] as String?; // [جديد]

    return NurseService(
      id: json['id'] as String,
      nurseId: json['nurse_id'] as String?,
      title: json['title'] as String,
      price: num.parse(json['price'].toString()),
      description: (json['description'] as String?) ?? '',
      tools: (json['tools'] as String?) ?? '',
      area: json['area'] as String,
      availableFrom: _parseTime(json['available_from'] as String),
      availableTo: _parseTime(json['available_to'] as String),
      excludedDays: List<String>.from(json['excluded_days'] ?? const []),
      isActive: (json['is_active'] as bool?) ?? true,
      nurse: nurseJson is Map<String, dynamic>
          ? ServiceNurse.fromJson(nurseJson)
          : null,
      createdAt: createdAtRaw == null
          ? null
          : DateTime.parse(createdAtRaw).toLocal(),
    );
  }

  /// للإضافة/التعديل. مفيهوش id ولا created_at (الداتا بيز بتولدهم).
  /// nurse_id بيتحط من الـ repo (الممرض المسجل دخوله) لو مش موجود هنا.
  Map<String, dynamic> toJson() {
    return {
      if (nurseId != null) 'nurse_id': nurseId,
      'title': title,
      'price': price,
      'description': description.isEmpty ? null : description,
      'tools': tools.isEmpty ? null : tools,
      'area': area,
      'available_from': _formatTime(availableFrom),
      'available_to': _formatTime(availableTo),
      'excluded_days': excludedDays,
      'is_active': isActive,
    };
  }

  /// [جديد] نسخة عامة من تنسيق الوقت للداتا بيز، عشان الـ repository يستخدمها
  /// في التعديل الجزئي ("09:00:00").
  static String timeToDb(TimeOfDay t) => _formatTime(t);

  // "09:00:00" -> TimeOfDay
  static TimeOfDay _parseTime(String value) {
    final p = value.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  // TimeOfDay -> "09:00:00"
  static String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}:00';
}

// ═══ [جديد] ═══════════════════════════════════════════════════════════
/// نتيجة "خدماتي": القايمة + العدّاد اللي فوق الشاشة ("خدمتان نشطتان من 3").
/// العدّادات محسوبة من القايمة نفسها، فمفيش حاجة تتفرق عن بعضها.
class MyServicesResult {
  const MyServicesResult({required this.services});

  final List<NurseService> services;

  int get totalCount => services.length;
  int get activeCount => services.where((s) => s.isActive).length;
}

// ═══ [جديد] ═══════════════════════════════════════════════════════════
/// فلاتر تصفح خدمات الممرضين (شاشة: اختر ممرض مباشرة).
/// كل الحقول اختيارية، والفلتر الفاضي بيرجّع كل الخدمات النشطة.
class ServiceFilters {
  const ServiceFilters({
    this.area,
    this.minPrice,
    this.maxPrice,
    this.searchQuery,
  });

  /// منطقة من assiutAreas، أو kAllAreas / null لكل المناطق.
  final String? area;
  final num? minPrice;
  final num? maxPrice;

  /// بحث في عنوان الخدمة.
  final String? searchQuery;

  /// فيه منطقة محددة فعلًا (مش "الكل").
  bool get hasArea => area != null && area!.isNotEmpty && area != kAllAreas;
}
