import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// AppColors and PrimaryButton come from the login file.
import '../starting_screens/login_screen.dart';


/// features/auth/presentation/otp_screen.dart
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const int _otpLength = 6; // change here for 4 / 5 / 6 digits
  static const int _resendSeconds = 45;

  final List<TextEditingController> _controllers =
      List.generate(_otpLength, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(_otpLength, (_) => FocusNode());

  Timer? _timer;
  int _secondsLeft = _resendSeconds;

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

  void _onVerify() {
    if (!_isComplete) return;
    // TODO: send _code to your backend / auth cubit
    debugPrint('OTP = $_code');
  }

  void _onResend() {
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes.first.requestFocus();
    _startTimer();
    // TODO: call resend-code API
  }

  String get _timerText {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final canResend = _secondsLeft <= 0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.white,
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
                    color: AppColors.softBlue,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.mark_chat_unread_outlined,
                      size: 30, color: AppColors.primary),
                ),
                const SizedBox(height: 28),
                const Text(
                  'خلّينا نتأكد من حسابك',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'بعتنالك رسالة فيها رمز من $_otpLength أرقام على البريد الالكتروني',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: AppColors.grey,
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  'رمز التحقق',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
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
                              end: i == _otpLength - 1 ? 0 : 8),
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
                    style: const TextStyle(fontSize: 11, color: AppColors.grey),
                  ),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  text: 'تأكيد ومتابعة',
                  onPressed: _isComplete ? _onVerify : null,
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: canResend ? _onResend : null,
                    child: Text(
                      'لم يصلك الرمز؟ إعادة الإرسال',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: canResend
                            ? AppColors.primary
                            : AppColors.primary.withOpacity(0.45),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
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
          child: const Icon(Icons.arrow_forward, color: AppColors.navy, size: 24),
        ),
        const Expanded(
          child: Text(
            'تأكيد الحساب',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ),
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.headset_mic_outlined,
              size: 18, color: AppColors.primary),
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
            color: AppColors.navy,
          ),
          cursorColor: AppColors.primary,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.softBlue,
            contentPadding: EdgeInsets.zero,
            enabledBorder: _border(AppColors.border, 1),
            focusedBorder: _border(AppColors.primary, 1.8),
          ),
          onChanged: onChanged,
        ),
      ),
    );
  }
}