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
];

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

  /// من صف الداتا بيز.
  factory NurseService.fromJson(Map<String, dynamic> json) {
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