import 'package:flutter/foundation.dart';
import 'package:home_nursing_platform/features/nurse_screens/models/nurse_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NurseRepository {
  NurseRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _bucket = 'nurse-documents';
  static const _allowedExtensions = {'jpg', 'jpeg', 'png', 'webp', 'heic'};

  String _extensionOf(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot == -1 || dot == fileName.length - 1) return 'jpg';
    final ext = fileName.substring(dot + 1).toLowerCase();
    return _allowedExtensions.contains(ext) ? ext : 'jpg';
  }

  String _contentTypeFor(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }

  /// يرفع مستند ويرجّع Signed URL صالح لمدة سنة.
  /// [baseName] اسم ثابت وآمن للملف (مثلاً national_id)، والامتداد بيتاخد من الملف الأصلي.
  Future<String> uploadNurseDocument({
    required String userId,
    required String baseName,
    required DocumentFile file,
  }) async {
    final ext = _extensionOf(file.name);

    // مسار معزول لكل ممرض: {userId}/{timestamp}_{baseName}.{ext}
    final destinationPath =
        '$userId/${DateTime.now().millisecondsSinceEpoch}_$baseName.$ext';

    try {
      await _client.storage
          .from(_bucket)
          .uploadBinary(
            destinationPath,
            file.bytes,
            fileOptions: FileOptions(
              contentType: _contentTypeFor(ext),
              upsert: false, // المسار فيه timestamp فمفيش داعي للـ overwrite
            ),
          );

      return await _client.storage
          .from(_bucket)
          .createSignedUrl(destinationPath, 60 * 60 * 24 * 365);
    } on StorageException catch (e) {
      throw Exception('Failed to upload document ($baseName): ${e.message}');
    }
  }

  /// يرفع المستندين ثم يسجل بيانات الممرض بحالة pending.
  Future<Nurse> registerNurseProfile({
    required Nurse nurse,
    required DocumentFile nationalId,
    required DocumentFile syndicateCard,
  }) async {
    debugPrint('Uploading documents for nurse: ${nurse.fullName}...');

    final nationalIdUrl = await uploadNurseDocument(
      userId: nurse.id,
      baseName: 'national_id',
      file: nationalId,
    );
    final syndicateCardUrl = await uploadNurseDocument(
      userId: nurse.id,
      baseName: 'syndicate_card',
      file: syndicateCard,
    );

    final nurseWithUrls = nurse.copyWith(
      nationalIdCardUrl: nationalIdUrl,
      syndicateCardUrl: syndicateCardUrl,
    );

    try {
      final data = await _client
          .from('nurses')
          .insert({...nurseWithUrls.toJson(), 'status': 'pending'})
          .select()
          .single();

      debugPrint('Nurse profile registered. Status: pending admin approval.');
      return Nurse.fromJson(data);
    } on PostgrestException catch (e) {
      throw Exception('Failed to insert nurse profile: ${e.message}');
    }
  }

  /// جلب بروفايل الممرض، ويرجّع null لو مش موجود (بدل ما يرمي exception).
  Future<Nurse?> findNurseProfile(String userId) async {
    try {
      final data = await _client
          .from('nurses')
          .select()
          .eq('id', userId)
          .maybeSingle();
      return data == null ? null : Nurse.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error finding nurse profile: ${e.message}');
      rethrow;
    }
  }

  /// تعديل بيانات الممرض الأساسية. الحالة والمستندات مش بتتعدل من هنا.
  Future<Nurse> updateNurseProfile({
    required String userId,
    required String fullName,
    required int age,
    required String gender,
    required String city,
    required String district,
    required String phoneNumber,
  }) async {
    try {
      final data = await _client
          .from('nurses')
          .update({
            'full_name': fullName,
            'age': age,
            'gender': gender,
            'city': city,
            'district': district,
            'phone_number': phoneNumber,
          })
          .eq('id', userId)
          .select()
          .single();
      return Nurse.fromJson(data);
    } on PostgrestException catch (e) {
      throw Exception('Failed to update nurse profile: ${e.message}');
    }
  }

  /// جلب حالة قبول حساب الممرض.
  Future<NurseStatusInfo> getNurseStatus(String userId) async {
    try {
      final data = await _client
          .from('nurses')
          .select('status, full_name, rejection_reason')
          .eq('id', userId)
          .single();
      return NurseStatusInfo.fromJson(data);
    } on PostgrestException catch (e) {
      throw Exception('Failed to retrieve nurse status: ${e.message}');
    }
  }
}
