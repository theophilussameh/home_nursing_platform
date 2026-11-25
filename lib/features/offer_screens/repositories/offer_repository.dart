import 'package:flutter/foundation.dart';
import 'package:home_nursing_platform/features/offer_screens/exceptions/business_exception.dart';
import 'package:home_nursing_platform/features/offer_screens/models/offer_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OfferRepository {
  OfferRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// 1. تقديم عرض جديد من ممرض على طلب مفتوح.
  Future<Offer> createOffer({
    required String requestId,
    required String nurseId,
    required num price,
    required DateTime arrivalTime,
  }) async {
    if (requestId.isEmpty || nurseId.isEmpty || price <= 0) {
      throw const BusinessException(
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
      throw mapPostgrestError(e);
    }
  }

  /// 2. جلب كل العروض المقدمة لطلب معين مع بيانات الممرضين (للمريض صاحب الطلب).
  Future<List<Offer>> getOffersForRequest(String requestId) async {
    try {
      final data =
          await _client.rpc(
                'get_offers_for_request',
                params: {'p_request_id': requestId},
              )
              as List<dynamic>;
      return data
          .map((e) => Offer.fromJson(e as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      debugPrint('Error fetching offers for request: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  /// 3. قبول عرض من المريض: العرض بيبقى accepted، والطلب in_progress،
  /// وبيتولد كود الوصول. باقي العروض بتفضل pending لحد الوصول.
  Future<AcceptOfferResult> acceptOffer(String offerId) async {
    if (offerId.isEmpty) {
      throw const BusinessException('رقم العرض مطلوب لقبول العرض.');
    }

    try {
      final data =
          await _client.rpc('accept_offer', params: {'p_offer_id': offerId})
              as Map<String, dynamic>;
      return AcceptOfferResult.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error accepting offer: ${e.message}');
      throw mapPostgrestError(e);
    }
  }
}
