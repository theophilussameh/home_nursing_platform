import 'package:flutter/foundation.dart';
import 'package:home_nursing_platform/features/offer_screens/models/offer_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OfferRepository {
  OfferRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// 1. تقديم عرض جديد من ممرض على طلب مفتوح
  Future<Offer> createOffer({
    required String requestId,
    required String nurseId,
    required num price,
    required DateTime arrivalTime,
  }) async {
    if (requestId.isEmpty || nurseId.isEmpty || price <= 0) {
      throw Exception(
        'جميع بيانات العرض (الطلب، الممرض، السعر، وموعد الوصول) مطلوبة.',
      );
    }

    try {
      final data = await _client
          .from('offers')
          .insert({
            'request_id': requestId,
            'nurse_id': nurseId,
            'price': price,
            'arrival_time': arrivalTime.toUtc().toIso8601String(),
            'status': 'pending',
          })
          .select()
          .single();
      return Offer.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error creating offer: ${e.message}');
      rethrow;
    }
  }

  /// 2. جلب كل العروض المقدمة لطلب معين مع بيانات الممرضين
  Future<List<Offer>> getOffersForRequest(String requestId) async {
    try {
      final data = await _client
          .from('offers')
          .select('''
            id,
            price,
            arrival_time,
            status,
            created_at,
            nurses (
              id,
              full_name,
              phone_number,
              city,
              district
            )
          ''')
          .eq('request_id', requestId)
          .order('created_at', ascending: false);
      return data.map(Offer.fromJson).toList();
    } on PostgrestException catch (e) {
      debugPrint('Error fetching offers for request: ${e.message}');
      rethrow;
    }
  }
}
