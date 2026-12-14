import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:home_nursing_platform/features/offer_screens/exceptions/business_exception.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// عدّلي المسار لو services_model.dart في فولدر تاني.
import '../models/offers_onservices_model.dart';
import '../models/services_model.dart';

/// خدمات الممرضين (جدول nurse_services): إضافة، تعديل، تفعيل/إيقاف، "خدماتي"،
/// تصفح المريض، وتفاصيل الخدمة، والحجوزات المباشرة الواردة للممرض.
/// مترجم من nurseServiceManager.js.
class NurseServiceRepository {
  NurseServiceRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _table = 'nurse_services';

  /// أعمدة التصفح + بيانات الممرض (inner join: خدمات الممرضين الموجودين بس).
  static const _browseColumns =
      'id, title, price, description, tools, area, available_from, '
      'available_to, excluded_days, created_at, '
      'nurses!inner(id, full_name, gender, city, district, status)';

  /// أعمدة التفاصيل: كل أعمدة الخدمة + بيانات الممرض (من غير status).
  static const _detailsColumns =
      '*, nurses(id, full_name, gender, phone_number, city, district)';

  // ───────────── helpers ─────────────

  void _validateArea(String area) {
    if (!assiutAreas.contains(area)) {
      throw const BusinessException(
        'المنطقة المختارة غير مدرجة ضمن مناطق أسيوط المعتمدة.',
      );
    }
  }

  void _validatePrice(num price) {
    if (price <= 0) {
      throw const BusinessException('يجب أن يكون سعر الخدمة أكبر من صفر.');
    }
  }

  /// نص فاضي (بعد trim) = null، عشان العمود يتمسح بدل ما يتخزن ''.
  String? _nullIfBlank(String? value) {
    final text = value?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  /// بيتأكد إن حساب الممرض معتمد (approved) قبل إضافة خدمات.
  /// ⚠️ ده تحقق من التطبيق بس (للرسالة الواضحة)؛ الحماية الحقيقية لازم تبقى في RLS.
  Future<void> _ensureNurseApproved(String nurseId) async {
    final nurse = await _client
        .from('nurses')
        .select('status')
        .eq('id', nurseId)
        .maybeSingle();

    if (nurse == null) {
      throw const BusinessException('حساب الممرض غير موجود.');
    }
    if (nurse['status'] != 'approved') {
      throw const BusinessException(
        'لا يمكن إضافة خدمات إلا بعد اعتماد حسابك من الإدارة.',
      );
    }
  }

  // ───────────── 1. إضافة خدمة (شاشة: أضف خدمة) ─────────────

  /// بتضيف خدمة جديدة للممرض. الخدمة بتتخزن دايمًا `is_active = true`.
  /// مرّري `id: ''` في الـ NurseService لأن الـ id بيتولد في الداتا بيز.
  Future<NurseService> createNurseService({
    required String nurseId,
    required NurseService service,
  }) async {
    final title = service.title.trim();
    if (nurseId.isEmpty || title.isEmpty || service.area.isEmpty) {
      throw const BusinessException(
        'جميع الحقول الأساسية مطلوبة (اسم الخدمة، السعر، المنطقة، ومواعيد العمل).',
      );
    }
    _validateArea(service.area);
    _validatePrice(service.price);

    try {
      await _ensureNurseApproved(nurseId);

      final data = await _client
          .from(_table)
          .insert({
            ...service.toJson(),
            'nurse_id': nurseId,
            'title': title,
            'description': _nullIfBlank(service.description),
            'tools': _nullIfBlank(service.tools),
            'is_active': true,
          })
          .select()
          .single();
      return NurseService.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error creating nurse service: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  // ───────────── 2. تعديل خدمة (شاشة: تعديل الخدمة) ─────────────

  /// تعديل جزئي: اللي بيتبعت بس هو اللي بيتغيّر.
  ///  • `null` = ما تغيّرش الحقل.
  ///  • `description` / `tools` بنص فاضي ('') = امسح القيمة.
  /// الممرض يعدّل خدماته بس (الشرط `nurse_id` جوه الـ query).
  Future<NurseService> updateNurseService({
    required String serviceId,
    required String nurseId,
    String? title,
    num? price,
    String? description,
    String? tools,
    String? area,
    TimeOfDay? availableFrom,
    TimeOfDay? availableTo,
    List<String>? excludedDays,
    bool? isActive,
  }) async {
    if (serviceId.isEmpty || nurseId.isEmpty) {
      throw const BusinessException('معرّف الخدمة ومعرّف الممرض مطلوبان.');
    }
    if (area != null) _validateArea(area);
    if (price != null) _validatePrice(price);
    if (title != null && title.trim().isEmpty) {
      throw const BusinessException('اسم الخدمة لا يمكن أن يكون فارغاً.');
    }

    final updates = <String, dynamic>{
      if (title != null) 'title': title.trim(),
      if (price != null) 'price': price,
      if (description != null) 'description': _nullIfBlank(description),
      if (tools != null) 'tools': _nullIfBlank(tools),
      if (area != null) 'area': area,
      if (availableFrom != null)
        'available_from': NurseService.timeToDb(availableFrom),
      if (availableTo != null)
        'available_to': NurseService.timeToDb(availableTo),
      if (excludedDays != null) 'excluded_days': excludedDays,
      if (isActive != null) 'is_active': isActive,
    };
    if (updates.isEmpty) {
      throw const BusinessException('لا توجد بيانات للتعديل.');
    }

    try {
      final data = await _client
          .from(_table)
          .update(updates)
          .eq('id', serviceId)
          .eq('nurse_id', nurseId) // حماية: الممرض يعدّل خدماته فقط
          .select()
          .maybeSingle();

      // مفيش صف اتحدّث: الخدمة مش موجودة أو مش بتاعة الممرض ده.
      if (data == null) {
        throw const BusinessException('الخدمة غير موجودة أو لا تخصك.');
      }
      return NurseService.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error updating nurse service: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  // ───────────── 3. تفعيل/إيقاف الخدمة مؤقتًا ─────────────

  Future<NurseService> toggleServiceStatus({
    required String serviceId,
    required String nurseId,
    required bool isActive,
  }) {
    return updateNurseService(
      serviceId: serviceId,
      nurseId: nurseId,
      isActive: isActive,
    );
  }

  // ───────────── 4. خدماتي (شاشة: خدماتي) ─────────────

  /// كل خدمات الممرض (الأحدث أولًا) + العدّادات (`totalCount` / `activeCount`).
  Future<MyServicesResult> getMyNurseServices(String nurseId) async {
    if (nurseId.isEmpty) {
      throw const BusinessException('معرّف الممرض مطلوب.');
    }

    try {
      final data = await _client
          .from(_table)
          .select()
          .eq('nurse_id', nurseId)
          .order('created_at', ascending: false);
      return MyServicesResult(
        services: data.map(NurseService.fromJson).toList(),
      );
    } on PostgrestException catch (e) {
      debugPrint('Error fetching my nurse services: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  // ───────────── 5. تصفح خدمات الممرضين (للمريض) ─────────────

  /// الخدمات النشطة لممرضين معتمدين بس، الأرخص أولًا.
  /// الفلاتر اختيارية: منطقة، حد أدنى/أقصى للسعر، بحث في العنوان.
  Future<List<NurseService>> browseNurseServices([
    ServiceFilters filters = const ServiceFilters(),
  ]) async {
    try {
      var query = _client
          .from(_table)
          .select(_browseColumns)
          .eq('is_active', true)
          .eq('nurses.status', 'approved'); // الممرضين المعتمدين فقط

      if (filters.hasArea) {
        query = query.eq('area', filters.area!);
      }

      final minPrice = filters.minPrice;
      if (minPrice != null) query = query.gte('price', minPrice);

      final maxPrice = filters.maxPrice;
      if (maxPrice != null) query = query.lte('price', maxPrice);

      final search = filters.searchQuery?.trim();
      if (search != null && search.isNotEmpty) {
        query = query.ilike('title', '%$search%');
      }

      final data = await query.order('price', ascending: true);
      return data.map(NurseService.fromJson).toList();
    } on PostgrestException catch (e) {
      debugPrint('Error browsing nurse services: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  // ───────────── 6. تفاصيل خدمة (شاشة: تفاصيل الخدمة) ─────────────

  /// الخدمة بكل بياناتها + بيانات الممرض (`service.nurse`) بما فيها رقم الموبايل.
  Future<NurseService> getServiceDetails(String serviceId) async {
    if (serviceId.isEmpty) {
      throw const BusinessException('معرّف الخدمة مطلوب.');
    }

    try {
      final data = await _client
          .from(_table)
          .select(_detailsColumns)
          .eq('id', serviceId)
          .maybeSingle();

      if (data == null) {
        throw const BusinessException('الخدمة غير موجودة.');
      }
      return NurseService.fromJson(data);
    } on PostgrestException catch (e) {
      debugPrint('Error fetching service details: ${e.message}');
      throw mapPostgrestError(e);
    }
  }

  // ───────────── 7. الحجوزات المباشرة الواردة للممرض ─────────────

  /// الحجوزات المباشرة الموجّهة للممرض الحالي (شاشة: العروض / طلبات قريبة منك):
  /// الجديدة (في انتظار ردّه) والمقبولة (في انتظار تأكيد الوصول بالكود).
  /// المقبولة الأول، وبعدها الأحدث. رقم الممرض بيتاخد من الجلسة على السيرفر.
  /// (الدالة get_incoming_direct_requests لازم تكون موجودة في الداتابيز.)
  Future<List<ServiceOffer>> getIncomingServiceOffers() async {
    try {
      final data =
          await _client.rpc('get_incoming_direct_requests') as List<dynamic>;
      return data
          .map((e) => ServiceOffer.fromJson(e as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      debugPrint('Error fetching incoming service offers: ${e.message}');
      throw mapPostgrestError(e);
    }
  }
}
