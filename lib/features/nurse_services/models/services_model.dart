import 'package:flutter/material.dart';

/// حالة الخدمة عند الممرض.
enum NurseServiceStatus { active, paused }

/// موديل مؤقت للخدمة.
/// TODO: استبدله بالموديل الحقيقي لما الزمايل يضيفوه، وظبّط أسماء الحقول.
class NurseService {
  const NurseService({
    required this.id,
    required this.name,
    required this.price,
    required this.from,
    required this.to,
    this.description = '',
    this.toolsUsed = '',
    this.excludedDay,
    this.status = NurseServiceStatus.active,
  });

  final String id;
  final String name;
  final num price;
  final String description;
  final String toolsUsed;

  /// اليوم المستثنى (null = من غير استثناء).
  final String? excludedDay;
  final TimeOfDay from;
  final TimeOfDay to;
  final NurseServiceStatus status;
}