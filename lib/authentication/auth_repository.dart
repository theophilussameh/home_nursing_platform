import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  AuthRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// 1. إنشاء حساب جديد بالإيميل وكلمة السر
  Future<AuthResponse> signUpWithPassword(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      throw Exception('الإيميل وكلمة السر مطلوبان لإنشاء الحساب.');
    }
    try {
      return await _client.auth.signUp(email: email, password: password);
    } on AuthException catch (e) {
      debugPrint('Error during Sign Up: ${e.message}');
      rethrow;
    }
  }

  /// 2. تأكيد كود الـ OTP المدخل من المستخدم
  Future<AuthResponse> verifySignupOTP(String email, String token) async {
    if (email.isEmpty || token.isEmpty) {
      throw Exception('الإيميل وكود OTP مطلوبان للتحقق.');
    }
    try {
      return await _client.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.signup,
      );
    } on AuthException catch (e) {
      debugPrint('Error verifying OTP: ${e.message}');
      rethrow;
    }
  }

  /// 3. تسجيل الدخول اليومي بالإيميل وكلمة السر
  Future<AuthResponse> loginWithPassword(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      throw Exception('الإيميل وكلمة السر مطلوبان لتسجيل الدخول.');
    }
    try {
      return await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } on AuthException catch (e) {
      debugPrint('Login failed: ${e.message}');
      rethrow;
    }
  }

  /// 4. إعادة إرسال كود تأكيد التسجيل
  Future<void> resendSignupOTP(String email) async {
    try {
      await _client.auth.resend(type: OtpType.signup, email: email);
    } on AuthException catch (e) {
      debugPrint('Error resending OTP: ${e.message}');
      rethrow;
    }
  }
}
