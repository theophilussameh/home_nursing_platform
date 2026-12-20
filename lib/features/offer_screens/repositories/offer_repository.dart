import 'package:flutter/foundation.dart';
import 'package:home_nursing_platform/features/offer_screens/exceptions/business_exception.dart';
import 'package:home_nursing_platform/features/offer_screens/models/offer_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OfferRepository {
  OfferRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// 1. تقديم عرض جديد من ممرض على طلب مفتوح (مدة الوصول بالدقائق).
  Future<Offer> createOffer({
    required String requestId,
    required String nurseId,
    required num price,
    required int arrivalMinutes,
  }) async {
    if (requestId.isEmpty || nurseId.isEmpty) {
      throw const BusinessException(
        'جميع بيانات العرض (الطلب، الممرض، السعر، ومدة الوصول بالدقائق) مطلوبة.',
      );
    }
    if (arrivalMinutes <= 0) {
      throw const BusinessException(
        'مدة الوصول يجب أن تكون رقماً صحيحاً بالدقائق (مثل 15 أو 30).',
      );
    }
    if (price <= 0) {
      throw const BusinessException('سعر العرض يجب أن يكون أكبر من الصفر.');
    }

    try {
      final data = await _client
          .from('offers')
          .insert({
            'request_id': requestId,
            'nurse_id': nurseId,
            'price': price,
            'arrival_time': arrivalMinutes, // رقم بالدقائق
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

  /// 4. إلغاء العرض من الممرض. لو كان مقبول والطلب in_progress،
  /// الطلب بيرجع open والكود والعنوان بيتمسحوا.
  Future<CancelOfferResult> cancelOfferByNurse(String offerId) async {
    if (offerId.isEmpty) {
      throw const BusinessException('رقم العرض مطلوب لإلغاء العرض.');
    }

    try {
      final data =
          await _client.rpc(
                'cancel_offer_by_nurse',
                params: {'p_offer_id': offerId},
              )
              as Map<String, dynamic>;
      return CancelOfferResult.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error cancelling offer: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  /// 5. رفض عرض من المريض (الطلب يفضل open لباقي الممرضين).
  Future<Offer> rejectOfferByPatient(String offerId) async {
    if (offerId.isEmpty) {
      throw const BusinessException('رقم العرض مطلوب.');
    }

    try {
      final data =
          await _client.rpc(
                'reject_offer_by_patient',
                params: {'p_offer_id': offerId},
              )
              as Map<String, dynamic>;
      return Offer.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error rejecting offer: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  /// 6. عروض الممرض اللي المريض قبلها وطلباتها لسه in_progress (في انتظار الزيارة).
  /// الدالة get_accepted_offers_for_nurse بتاخد رقم الممرض من الجلسة على السيرفر،
  /// ومبترجعش كود الوصول. اسم المريض بييجي معاها لأن الممرض مالوش صلاحية
  /// يقرا جدول patients.
  Future<List<AcceptedOfferItem>> getAcceptedOffersForNurse(
    String nurseId,
  ) async {
    try {
      final data =
          await _client.rpc('get_accepted_offers_for_nurse') as List<dynamic>;
      return data
          .map((e) => AcceptedOfferItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      debugPrint('Error fetching accepted offers: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  /// عرض الممرض الحالي (pending/accepted) على طلب معين، أو null.
  /// بيمنع تكرار العروض وبيظهر زرار الإلغاء.
  Future<Offer?> getMyOfferForRequest({
    required String requestId,
    required String nurseId,
  }) async {
    try {
      final data = await _client
          .from('offers')
          .select()
          .eq('request_id', requestId)
          .eq('nurse_id', nurseId)
          .neq('status', 'rejected')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      return data == null ? null : Offer.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error fetching my offer: ${e.message}');
      throw mapPostgrestError(e);
    }
  }
}
