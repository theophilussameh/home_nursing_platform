import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_nursing_platform/authentication/auth_repository.dart';
import 'package:home_nursing_platform/features/patient_screens/models/patient_model.dart';
import 'package:home_nursing_platform/features/patient_screens/repositories/patient_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, PostgrestException;
import '../patient_screens/screens/main_patient.dart';

// عدّل المسارات دي حسب مكان الملف عندك
import '../../core/colors/colors.dart';
import '../patient_screens/shared_widgets/custom_widget.dart';

/// لون خلفية الأيقونة وخانات الكود (كان AppColors.softBlue)
const _kSoftBlue = Color(0xFFEAF2FE);

/// features/auth/presentation/otp_screen.dart
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.email, required this.patient});

  final String email;
  final Patient patient;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const int _otpLength = 6; // change here for 4 / 5 / 6 digits
  static const int _resendSeconds = 45;

  final _authRepo = AuthRepository();
  final _patientRepo = PatientRepository();

  final List<TextEditingController> _controllers = List.generate(
    _otpLength,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(
    _otpLength,
    (_) => FocusNode(),
  );

  Timer? _timer;
  int _secondsLeft = _resendSeconds;

  bool _isLoading = false;

  /// لو التحقق نجح بس حفظ البروفايل فشل، منعيدش التحقق (الكود بيتستخدم مرة واحدة)
  bool _verified = false;

  String get _code => _controllers.map((c) => c.text).join();
  bool get _isComplete => _code.length == _otpLength;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes.first.requestFocus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        t.cancel();
      }
      if (mounted) setState(() => _secondsLeft--);
    });
  }

  void _clearCode() {
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes.first.requestFocus();
    if (mounted) setState(() {});
  }

  void _onChanged(int index, String value) {
    // Handles paste: distribute pasted digits across the boxes
    if (value.length > 1) {
      final digits = value.replaceAll(RegExp(r'\D'), '');
      for (var i = 0; i < _otpLength; i++) {
        final pos = index + i;
        if (pos < _otpLength && i < digits.length) {
          _controllers[pos].text = digits[i];
        }
      }
      final next = (index + digits.length).clamp(0, _otpLength - 1);
      _focusNodes[next].requestFocus();
    } else if (value.isNotEmpty && index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    setState(() {});
  }

  KeyEventResult _onKey(int index, KeyEvent event) {
    // Backspace on an empty box -> go back to the previous box
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      setState(() {});
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ───────────── Actions ─────────────

  Future<void> _onVerify() async {
    if (!_isComplete || _isLoading) return;

    setState(() => _isLoading = true);

    try {
      if (!_verified) {
        final res = await _authRepo.verifySignupOTP(widget.email, _code);
        if (res.session == null) {
          _showMessage('تعذر التحقق، حاول مجدداً');
          return;
        }
        _verified = true;
      }

      final saved = await _patientRepo.registerPatientProfile(widget.patient);

      if (!mounted) return;
      _showMessage('تم إنشاء حسابك بنجاح');
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => MainPatientScreen(patient: saved)),
            (route) => false,
      );
    } on AuthException catch (e) {
      _showMessage(_authErrorMessage(e));
      _clearCode();
    } on PostgrestException {
      _showMessage('حصل خطأ أثناء حفظ بياناتك، حاول تاني');
    } catch (_) {
      _showMessage('حدث خطأ، حاول مجدداً');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _onResend() async {
    if (_secondsLeft > 0 || _isLoading) return;

    try {
      await _authRepo.resendSignupOTP(widget.email);
      _clearCode();
      _startTimer();
      _showMessage('بعتنا رمز جديد على بريدك');
    } on AuthException catch (e) {
      _showMessage(_authErrorMessage(e));
    } catch (_) {
      _showMessage('حدث خطأ، حاول مجدداً');
    }
  }

  String _authErrorMessage(AuthException e) {
    switch (e.code) {
      case 'otp_expired':
        return 'الرمز غلط أو انتهت صلاحيته';
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return 'حاولت كتير، استنى شوية وجرّب تاني';
      default:
        return 'حدث خطأ، حاول مجدداً';
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String get _timerText {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ───────────── ui ─────────────

  @override
  Widget build(BuildContext context) {
    final canResend = _secondsLeft <= 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              _TopBar(onBack: () => Navigator.maybePop(context)),
              const SizedBox(height: 32),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: _kSoftBlue,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.mark_chat_unread_outlined,
                  size: 30,
                  color: kBlue,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'خلّينا نتأكد من حسابك',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'بعتنالك رسالة فيها رمز من $_otpLength أرقام على البريد الالكتروني',
                style: const TextStyle(fontSize: 13, height: 1.6, color: kGrey),
              ),
              const SizedBox(height: 4),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    widget.email,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: kNavy,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'رمز التحقق',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 12),
              // OTP digits are entered left-to-right. Remove this
              // Directionality wrapper if the design needs right-to-left.
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: List.generate(_otpLength, (i) {
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: i == _otpLength - 1 ? 0 : 8,
                        ),
                        child: _OtpBox(
                          controller: _controllers[i],
                          focusNode: _focusNodes[i],
                          onChanged: (v) => _onChanged(i, v),
                          onKey: (e) => _onKey(i, e),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  canResend
                      ? 'تقدر تطلب رمز جديد الآن'
                      : 'تقدر تطلب رمز جديد بعد $_timerText',
                  style: const TextStyle(fontSize: 11, color: kGrey),
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                text: 'تأكيد ومتابعة',
                isLoading: _isLoading,
                onPressed: (_isComplete && !_isLoading) ? _onVerify : null,
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: (canResend && !_isLoading) ? _onResend : null,
                  child: Text(
                    'لم يصلك الرمز؟ إعادة الإرسال',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: canResend ? kBlue : kBlue.withValues(alpha: 0.45),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

/// ---------- Private widgets ----------
class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // First child sits on the right in RTL (back arrow)
        InkWell(
          onTap: onBack,
          child: const Icon(Icons.arrow_forward, color: kNavy, size: 24),
        ),
        const Expanded(
          child: Text(
            'تأكيد الحساب',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: kNavy,
            ),
          ),
        ),
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _kSoftBlue,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.headset_mic_outlined, size: 18, color: kBlue),
        ),
      ],
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final KeyEventResult Function(KeyEvent) onKey;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onKey,
  });

  OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: width),
  );

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.85,
      child: Focus(
        onKeyEvent: (_, event) => onKey(event),
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          autofillHints: const [AutofillHints.oneTimeCode],
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          // No maxLength so pasted codes can be spread across boxes
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: kNavy,
          ),
          cursorColor: kBlue,
          decoration: InputDecoration(
            filled: true,
            fillColor: _kSoftBlue,
            contentPadding: EdgeInsets.zero,
            enabledBorder: _border(kBorder, 1),
            focusedBorder: _border(kBlue, 1.8),
          ),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
