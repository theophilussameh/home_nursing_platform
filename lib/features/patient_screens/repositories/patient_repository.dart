import 'package:flutter/foundation.dart';
import 'package:home_nursing_platform/features/patient_screens/models/patient_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PatientRepository {
  PatientRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// تسجيل بروفايل مريض جديد.
  Future<Patient> registerPatientProfile(Patient patient) async {
    if (patient.id.isEmpty ||
        patient.fullName.isEmpty ||
        patient.cityAndDistrict.isEmpty ||
        patient.phoneNumber.isEmpty ||
        patient.email.isEmpty) {
      throw Exception('All fields including phone number are required.');
    }

    try {
      final data = await _client
          .from('patients')
          .insert(patient.toJson())
          .select()
          .single();
      return Patient.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error inserting patient profile: ${e.message}');
      rethrow;
    }
  }

  /// جلب بروفايل المريض بالـ ID.
  Future<Patient> getPatientProfile(String patientId) async {
    try {
      final data = await _client
          .from('patients')
          .select()
          .eq('id', patientId)
          .single();
      return Patient.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error fetching patient profile: ${e.message}');
      rethrow;
    }
  }

  /// تعديل بيانات المريض (الاسم، المنطقة، الموبايل). الإيميل و الـ id مبيتغيّروش.
  Future<Patient> updatePatientProfile(Patient patient) async {
    try {
      final data = await _client
          .from('patients')
          .update({
            'full_name': patient.fullName,
            'city_and_district': patient.cityAndDistrict,
            'phone_number': patient.phoneNumber,
          })
          .eq('id', patient.id)
          .select()
          .single();
      return Patient.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error updating patient profile: ${e.message}');
      rethrow;
    }
  }

  /// جلب بروفايل المريض، ويرجّع null لو مش موجود (بدل ما يرمي exception).
  Future<Patient?> findPatientProfile(String patientId) async {
    try {
      final data = await _client
          .from('patients')
          .select()
          .eq('id', patientId)
          .maybeSingle();
      return data == null ? null : Patient.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error finding patient profile: ${e.message}');
      rethrow;
    }
  }
}
