import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import '../../utils/theme.dart';
import '../home/home_screen.dart';
import 'signup_screen.dart';
import 'onboarding_screen.dart';
import '../../utils/logo_asset.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _loading = false, _showPass = false;
  String? _error;

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      setState(() => _error = 'Please enter email and password');
      return;
    }
    setState(() { _loading = true; _error = null; });
    final err = await AuthService.signIn(
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() { _error = err; _loading = false; });
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
            (_) => false,
      );
    }
  }

  Future<void> _googleLogin() async {
    setState(() { _loading = true; _error = null; });
    try {
      final err = await AuthService.signInWithGoogle();
      if (!mounted) return;

      // User ne cancel kiya
      if (err == null && FirebaseAuth.instance.currentUser == null) {
        setState(() => _loading = false);
        return;
      }

      if (err != null) {
        setState(() { _error = err; _loading = false; });
        return;
      }

      // Google login success — onboarding check
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() { _error = 'Login failed. Please try again.'; _loading = false; });
        return;
      }

      bool onboarded = false;
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        onboarded = doc.data()?['onboarded'] == true;
      } catch (_) {
        // Firestore error pe bhi HomeScreen pe jao
        onboarded = true;
      }

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => onboarded
              ? const HomeScreen()
              : const OnboardingScreen(),
        ),
            (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Google Sign-In failed. Please try again.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height - 80),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 24),
              // ── App Icon ──
              SizedBox(
                width: 80, height: 80,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: AppColors.primary.withOpacity(0.45), blurRadius: 28, spreadRadius: 2),
                        ],
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.memory(kLogoBytes, width: 80, height: 80, fit: BoxFit.cover),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              const Text('Welcome\nback', style: TextStyle(color: AppColors.textWhite, fontSize: 38, fontWeight: FontWeight.w900, height: 1.05, letterSpacing: -1.2)),
              const SizedBox(height: 8),
              const Text('Sign in to your CureHealth account', style: TextStyle(color: AppColors.textSecondary, fontSize: 15)),
              const SizedBox(height: 36),

              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.danger.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.danger.withOpacity(0.25))),
                  child: Row(children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 16),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 13))),
                  ]),
                ),
                const SizedBox(height: 20),
              ],

              const Text('EMAIL', style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
              const SizedBox(height: 8),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                onChanged: (_) => setState(() => _error = null),
                style: const TextStyle(color: AppColors.textWhite, fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'you@example.com',
                  prefixIcon: const Icon(Icons.mail_outline_rounded, color: AppColors.textMuted, size: 20),
                  filled: true, fillColor: AppColors.bgCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.bgCardBorder)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.bgCardBorder)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
                ),
              ),
              const SizedBox(height: 20),

              const Text('PASSWORD', style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
              const SizedBox(height: 8),
              TextField(
                controller: _passCtrl,
                obscureText: !_showPass,
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _login(),
                style: const TextStyle(color: AppColors.textWhite, fontSize: 15),
                decoration: InputDecoration(
                  hintText: '••••••••',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.textMuted, size: 20),
                  suffixIcon: GestureDetector(
                    onTap: () => setState(() => _showPass = !_showPass),
                    child: Icon(_showPass ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.textMuted, size: 20),
                  ),
                  filled: true, fillColor: AppColors.bgCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.bgCardBorder)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.bgCardBorder)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
                ),
              ),
              const SizedBox(height: 12),

              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: () async {
                    if (_emailCtrl.text.isNotEmpty) {
                      await AuthService.resetPassword(_emailCtrl.text.trim());
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reset link sent!'), backgroundColor: AppColors.success, behavior: SnackBarBehavior.floating));
                    } else {
                      setState(() => _error = 'Enter email first to reset password');
                    }
                  },
                  child: const Text('Forgot password?', style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 28),

              GestureDetector(
                onTap: _loading ? null : _login,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: AppColors.primaryGlow, blurRadius: 20, offset: const Offset(0, 6))],
                  ),
                  child: Center(child: _loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.bg))
                      : const Text('Sign In', style: TextStyle(color: AppColors.bg, fontWeight: FontWeight.w800, fontSize: 16, letterSpacing: 0.3))),
                ),
              ),
              const SizedBox(height: 20),

              Row(children: [
                const Expanded(child: Divider(color: AppColors.bgCardBorder)),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Text('or', style: TextStyle(color: AppColors.textMuted.withOpacity(0.7), fontSize: 13))),
                const Expanded(child: Divider(color: AppColors.bgCardBorder)),
              ]),
              const SizedBox(height: 20),

              GestureDetector(
                onTap: _loading ? null : _googleLogin,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.bgCardBorder),
                  ),
                  child: const Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('G', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, fontFamily: 'serif')),
                    SizedBox(width: 12),
                    Text('Continue with Google', style: TextStyle(color: AppColors.textWhite, fontSize: 15, fontWeight: FontWeight.w600)),
                  ])),
                ),
              ),
              const SizedBox(height: 36),

              Center(child: GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignupScreen())),
                child: RichText(text: const TextSpan(
                  text: "Don't have an account?  ",
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                  children: [TextSpan(text: 'Create one', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700))],
                )),
              )),
              const SizedBox(height: 24),
            ]),
          ),
        ),
      ),
    );
  }
}