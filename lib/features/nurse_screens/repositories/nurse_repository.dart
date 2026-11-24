import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:home_nursing_platform/features/nurse_screens/models/nurse_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NurseRepository {
  NurseRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _bucket = 'nurse-documents';

  /// يرفع مستند ويرجّع Signed URL صالح لمدة سنة.
  Future<String> uploadNurseDocument({
    required String userId,
    required File file,
    required String fileName,
  }) async {
    // مسار معزول لكل ممرض: {userId}/{timestamp}_{fileName}
    final destinationPath =
        '$userId/${DateTime.now().millisecondsSinceEpoch}_$fileName';

    try {
      await _client.storage
          .from(_bucket)
          .upload(
            destinationPath,
            file,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );

      return await _client.storage
          .from(_bucket)
          .createSignedUrl(destinationPath, 60 * 60 * 24 * 365);
    } on StorageException catch (e) {
      throw Exception('Failed to upload document ($fileName): ${e.message}');
    }
  }

  /// يرفع المستندين ثم يسجل بيانات الممرض بحالة pending.
  Future<Nurse> registerNurseProfile({
    required Nurse nurse,
    required File nationalIdFile,
    required File syndicateCardFile,
  }) async {
    debugPrint('Uploading documents for nurse: ${nurse.fullName}...');

    final nationalIdUrl = await uploadNurseDocument(
      userId: nurse.id,
      file: nationalIdFile,
      fileName: 'national_id.jpg',
    );
    final syndicateCardUrl = await uploadNurseDocument(
      userId: nurse.id,
      file: syndicateCardFile,
      fileName: 'syndicate_card.jpg',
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
