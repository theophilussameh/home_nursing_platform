import 'package:supabase_flutter/supabase_flutter.dart';

/// خطأ منطقي (قاعدة عمل) رسالته جاهزة للعرض للمستخدم،
/// زي: "لا يمكن إلغاء الطلب بعد وصول الممرض".
class BusinessException implements Exception {
  const BusinessException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// دوال Postgres بترمي أخطاء المنطق بـ RAISE EXCEPTION (كود P0001)،
/// فبنحوّلها لـ BusinessException، وأي خطأ تاني بيفضل زي ما هو.
Object mapPostgrestError(PostgrestException e) =>
    e.code == 'P0001' ? BusinessException(e.message) : e;
