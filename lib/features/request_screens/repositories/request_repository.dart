import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:home_nursing_platform/features/offer_screens/exceptions/business_exception.dart';
import 'package:home_nursing_platform/features/request_screens/models/request_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RequestRepository {
  RequestRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  // ───────────── helpers ─────────────

  /// 'YYYY-MM-DD' (الصيغة اللي عمود scheduled_date بيستناها).
  static String _dateString(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// 'HH:MM' (الصيغة اللي عمود scheduled_time بيستناها).
  static String _timeString(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';

  /// 1. إنشاء طلب خدمة تمريضية جديد من المريض.
  /// التاريخ والوقت إجباريين، والسعر المقترح اختياري (لو اتكتب لازم يكون أكبر من صفر).
  Future<PatientRequest> createPatientRequest({
    required String patientId,
    required String title,
    String? description,
    required String cityAndDistrict,
    double? suggestedPrice,
    required DateTime scheduledDate,
    required TimeOfDay scheduledTime,
  }) async {
    if (patientId.isEmpty || title.isEmpty || cityAndDistrict.isEmpty) {
      throw const BusinessException(
        'جميع البيانات الأساسية مطلوبة (العنوان، الموقع، التاريخ، والوقت).',
      );
    }

    if (suggestedPrice != null && suggestedPrice <= 0) {
      throw const BusinessException('السعر المقترح يجب أن يكون أكبر من الصفر.');
    }

    try {
      final data = await _client
          .from('requests')
          .insert({
            'patient_id': patientId,
            'title': title,
            'description': description ?? '',
            'city_and_district': cityAndDistrict,
            'suggested_price': suggestedPrice,
            'scheduled_date': _dateString(scheduledDate),
            'scheduled_time': _timeString(scheduledTime),
            'status': 'open',
          })
          .select()
          .single();
      return PatientRequest.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error creating patient request: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  /// جلب كل الطلبات الخاصة بمريض معين (الأحدث أولًا).
  Future<List<PatientRequest>> getPatientRequests(String patientId) async {
    try {
      final data = await _client
          .from('requests')
          .select()
          .eq('patient_id', patientId)
          .order('created_at', ascending: false);
      return data.map(PatientRequest.fromJson).toList();
    } on PostgrestException catch (e) {
      debugPrint('Error fetching patient requests: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  /// كود الوصول (4 أرقام) اللي المريض بيقوله للممرض.
  /// بيرجّع null لو الطلب لسه مفيهوش عرض مقبول.
  Future<String?> getArrivalCode(String requestId) async {
    try {
      final code = await _client.rpc(
        'get_arrival_code',
        params: {'p_request_id': requestId},
      );
      return code as String?;
    } on PostgrestException catch (e) {
      debugPrint('Error fetching arrival code: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  /// 2. تأكيد وصول الممرض بكود الـ 4 أرقام (بيتنادى من حساب الممرض).
  /// رقم الممرض بيتاخد من الجلسة على السيرفر، مش من التطبيق.
  Future<PatientRequest> markNurseArrived({
    required String requestId,
    required String enteredCode,
  }) async {
    final code = enteredCode.trim();
    if (requestId.isEmpty || !RegExp(r'^\d{4}$').hasMatch(code)) {
      throw const BusinessException(
        'رقم الطلب وكود التأكيد (4 أرقام) مطلوبين.',
      );
    }

    try {
      final data =
          await _client.rpc(
                'mark_nurse_arrived',
                params: {'p_request_id': requestId, 'p_code': code},
              )
              as Map<String, dynamic>;

      switch (data['result']) {
        case 'arrived':
          return PatientRequest.fromJson(
            data['request'] as Map<String, dynamic>,
          );
        case 'locked':
          throw const BusinessException(
            'تم تجاوز عدد المحاولات المسموح بها، تواصل مع الدعم الفني.',
          );
        default:
          throw const BusinessException(
            'كود التأكيد غير صحيح! تأكد من الرقم من المريض.',
          );
      }
    } on PostgrestException catch (e) {
      debugPrint('Error marking nurse arrived: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  /// 3. إلغاء الطلب من طرف المريض (ممنوع بعد وصول الممرض).
  /// العروض المعلقة بتتحول لـ rejected تلقائيًا.
  Future<PatientRequest> cancelRequest(String requestId) async {
    if (requestId.isEmpty) {
      throw const BusinessException('رقم الطلب مطلوب لإلغاء الطلب.');
    }

    try {
      final data =
          await _client.rpc(
                'cancel_request',
                params: {'p_request_id': requestId},
              )
              as Map<String, dynamic>;
      return PatientRequest.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error cancelling request: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  /// 4. إنهاء الطلب بعد انتهاء الزيارة.
  Future<PatientRequest> completeRequest(String requestId) async {
    if (requestId.isEmpty) {
      throw const BusinessException('رقم الطلب مطلوب لإكمال الطلب.');
    }

    try {
      final data =
          await _client.rpc(
                'complete_request',
                params: {'p_request_id': requestId},
              )
              as Map<String, dynamic>;
      return PatientRequest.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error completing request: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  /// 5. إضافة (أو تعديل) العنوان التفصيلي من المريض بعد قبول العرض.
  /// التحديث بيحصل بس لو الطلب لسه in_progress (الشرط جوه الـ query نفسه)،
  /// وملكية الطلب بتتحقق من سياسات RLS على السيرفر.
  Future<PatientRequest> addDetailedAddress({
    required String requestId,
    required String detailedAddress,
  }) async {
    final address = detailedAddress.trim();
    if (requestId.isEmpty || address.isEmpty) {
      throw const BusinessException('رقم الطلب والعنوان التفصيلي مطلوبين.');
    }

    try {
      final data = await _client
          .from('requests')
          .update({'detailed_address': address})
          .eq('id', requestId)
          .eq('status', RequestStatus.inProgress.value)
          .select()
          .maybeSingle();

      // مفيش صف اتحدّث: الطلب مش موجود، أو مش بتاعك، أو لسه ماتقبلش له عرض.
      if (data == null) {
        throw const BusinessException(
          'يمكن إضافة العنوان التفصيلي فقط بعد قبول عرض الممرض.',
        );
      }
      return PatientRequest.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error adding detailed address: ${e.message}');
      throw mapPostgrestError(e);
    }
  }
}
