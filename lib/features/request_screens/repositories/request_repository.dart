import 'package:flutter/foundation.dart';
import 'package:home_nursing_platform/features/request_screens/models/request_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RequestRepository {
  RequestRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// إنشاء طلب خدمة جديد للمريض.
  Future<PatientRequest> createPatientRequest({
    required String patientId,
    required String title,
    String? description,
    required String cityAndDistrict,
  }) async {
    if (patientId.isEmpty || title.isEmpty || cityAndDistrict.isEmpty) {
      throw Exception(
        'بيانات الطلب الأساسية (المريض، العنوان، والمنطقة) مطلوبة.',
      );
    }

    try {
      final data = await _client
          .from('requests')
          .insert({
            'patient_id': patientId,
            'title': title,
            'description': (description == null || description.isEmpty)
                ? null
                : description,
            'city_and_district': cityAndDistrict,
            'status': 'open',
          })
          .select()
          .single();
      return PatientRequest.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error creating request: ${e.message}');
      rethrow;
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
      rethrow;
    }
  }
}
