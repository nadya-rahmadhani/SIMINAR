import 'dart:async';

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';

class ForgotPasswordPage extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  static const int resendSeconds = 60;

  final formKey = GlobalKey<FormState>();
  late final TextEditingController emailController;
  final codeController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  Timer? timer;
  int secondsLeft = 0;
  int step = 1; // 1 = isi email, 2 = isi kode & kata sandi baru
  bool obscurePassword = true;
  bool obscureConfirm = true;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    emailController = TextEditingController(
      text: widget.initialEmail.contains('@') ? widget.initialEmail : '',
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    emailController.dispose();
    codeController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  void startTimer() {
    timer?.cancel();
    setState(() => secondsLeft = resendSeconds);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (secondsLeft <= 1) {
        t.cancel();
        if (mounted) setState(() => secondsLeft = 0);
      } else {
        if (mounted) setState(() => secondsLeft--);
      }
    });
  }

  String get timerText {
    final m = (secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> sendCode() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      await AuthService.sendResetCode(emailController.text);
      if (!mounted) return;
      startTimer();
      setState(() => step = 2);
      showMessage(context, 'Kode verifikasi telah dikirim ke email Anda.');
    } catch (e) {
      if (mounted) {
        showMessage(context, AuthService.friendlyError(e), error: true);
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> resend() async {
    if (secondsLeft > 0 || loading) return;
    try {
      await AuthService.sendResetCode(emailController.text);
      codeController.clear();
      startTimer();
      if (mounted) showMessage(context, 'Kode baru telah dikirim.');
    } catch (e) {
      if (mounted) {
        showMessage(context, AuthService.friendlyError(e), error: true);
      }
    }
  }

  Future<void> resetPassword() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      await AuthService.resetPassword(
        email: emailController.text,
        code: codeController.text,
        newPassword: passwordController.text,
      );
      if (!mounted) return;
      showMessage(context, 'Kata sandi berhasil diubah. Silakan masuk.');
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (mounted) {
        showMessage(context, AuthService.friendlyError(e), error: true);
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStep1 = step == 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            const HeaderBackground(),
            Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                          onPressed: () {
                            if (!isStep1) {
                              setState(() => step = 1);
                            } else {
                              Navigator.pop(context);
                            }
                          },
                          icon: const Icon(Icons.arrow_back,
                              color: darkBlue, size: 22),
                        ),
                        const SizedBox(height: 8),
                        const SiminarLogo(),
                        const SizedBox(height: 36),
                        const Text(
                          'LUPA KATA SANDI',
                          style: TextStyle(
                            color: primaryBlue,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isStep1 ? 'Atur ulang kata sandi' : 'Buat kata sandi baru',
                          style: const TextStyle(
                            color: textColor,
                            fontSize: 26,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isStep1
                              ? 'Masukkan email akunmu, kami kirim kode 6 digit.'
                              : 'Masukkan kode yang dikirim ke ${emailController.text.trim()}.',
                          style: const TextStyle(
                              color: Colors.blueGrey, fontSize: 13),
                        ),
                        const SizedBox(height: 30),
                        if (isStep1) ...[
                          AuthTextField(
                            label: 'Email',
                            hint: 'nama@email.com',
                            icon: Icons.email_outlined,
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Email wajib diisi';
                              }
                              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(v.trim())) {
                                return 'Format email tidak valid';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 28),
                          PrimaryButton(
                            text: 'Kirim Kode',
                            loading: loading,
                            onPressed: sendCode,
                          ),
                        ] else ...[
                          AuthTextField(
                            label: 'Kode verifikasi',
                            hint: '6 digit kode dari email',
                            icon: Icons.pin_outlined,
                            controller: codeController,
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              final c = (v ?? '').trim();
                              if (c.isEmpty) return 'Kode wajib diisi';
                              if (!RegExp(r'^[0-9]{6}$').hasMatch(c)) {
                                return 'Kode harus 6 digit angka';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          AuthTextField(
                            label: 'Kata sandi baru',
                            hint: 'Min. 8 karakter, huruf & angka',
                            icon: Icons.lock_outline,
                            controller: passwordController,
                            obscureText: obscurePassword,
                            suffix: PasswordToggle(
                              obscure: obscurePassword,
                              onToggle: () => setState(
                                  () => obscurePassword = !obscurePassword),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Kata sandi wajib diisi';
                              }
                              if (v.length < 8) {
                                return 'Kata sandi minimal 8 karakter';
                              }
                              if (!RegExp(r'[A-Za-z]').hasMatch(v) ||
                                  !RegExp(r'[0-9]').hasMatch(v)) {
                                return 'Harus mengandung huruf dan angka';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          AuthTextField(
                            label: 'Konfirmasi kata sandi baru',
                            hint: 'Ulangi kata sandi',
                            icon: Icons.lock_reset_outlined,
                            controller: confirmController,
                            obscureText: obscureConfirm,
                            suffix: PasswordToggle(
                              obscure: obscureConfirm,
                              onToggle: () => setState(
                                  () => obscureConfirm = !obscureConfirm),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Konfirmasi kata sandi wajib diisi';
                              }
                              if (v != passwordController.text) {
                                return 'Kata sandi tidak sama';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 28),
                          PrimaryButton(
                            text: 'Simpan Kata Sandi',
                            loading: loading,
                            onPressed: resetPassword,
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Text(
                                  'Belum menerima kode? ',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.blueGrey),
                                ),
                                GestureDetector(
                                  onTap: resend,
                                  child: Text(
                                    secondsLeft > 0
                                        ? 'Kirim ulang ($timerText)'
                                        : 'Kirim ulang',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: secondsLeft > 0
                                          ? Colors.blueGrey
                                          : primaryBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}