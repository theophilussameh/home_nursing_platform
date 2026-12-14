class VisitAddress {
  const VisitAddress({
    required this.governorate,
    required this.center,
    required this.street,
    required this.building,
    required this.floor,
    this.landmark,
    this.instructions,
  });

  final String governorate;
  final String center;
  final String street;
  final String building;
  final String floor;
  final String? landmark;
  final String? instructions;

  String get asText => [
    'المحافظة: $governorate',
    'المركز: $center',
    'الشارع: $street',
    'رقم العمارة: $building',
    'الدور: $floor',
    if (landmark != null) 'علامة مميزة: $landmark',
    if (instructions != null) 'تعليمات إضافية: $instructions',
  ].join('\n');

}