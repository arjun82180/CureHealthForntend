import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../utils/theme.dart';
import '../../utils/logo_asset.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;
  bool _done = false; // email sent state

  Future<void> _signUp() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your name.'); return;
    }
    if (_passCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Passwords do not match.'); return;
    }
    if (_passCtrl.text.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.'); return;
    }

    setState(() { _loading = true; _error = null; });
    final err = await AuthService.signUp(
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
      name: _nameCtrl.text.trim(),
    );
    if (mounted) {
      setState(() => _loading = false);
      if (err != null) {
        setState(() => _error = err);
      } else {
        setState(() => _done = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          color: Color(0xFF0A0E1A),
        ),
        child: SafeArea(
          child: _done
              ? _verificationView()
              : SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _formView(),
          ),
        ),
      ),
    );
  }

  Widget _formView() => Column(
    children: [
      const SizedBox(height: 32),
      Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      const SizedBox(height: 8),
      // ── App Icon — same as splash screen ──
      Container(
        width: 90, height: 90,
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: const Color(0xFF00D4AA).withOpacity(0.55), blurRadius: 35, spreadRadius: 3),
            BoxShadow(color: const Color(0xFF00D4AA).withOpacity(0.2), blurRadius: 70, spreadRadius: 10),
          ],
        ),
        child: Image.memory(kLogoBytes, fit: BoxFit.contain),
      ),
      const SizedBox(height: 12),
      const Text('Create Account',
          style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 26, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text('Join your personal health assistant',
          style: TextStyle(color: Color(0xFF8B9EC7), fontSize: 14)),
      const SizedBox(height: 28),
      if (_error != null) ...[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.danger.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.danger.withOpacity(0.3)),
          ),
          child: Row(children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 13))),
          ]),
        ),
        const SizedBox(height: 14),
      ],
      _darkField(_nameCtrl, 'Full Name', Icons.person_outlined),
      const SizedBox(height: 12),
      _darkField(_emailCtrl, 'Email Address', Icons.email_outlined, type: TextInputType.emailAddress),
      const SizedBox(height: 12),
      _darkPasswordField(),
      const SizedBox(height: 12),
      _darkField(_confirmCtrl, 'Confirm Password', Icons.lock_outlined, obscure: true),
      const SizedBox(height: 24),
      GestureDetector(
        onTap: _loading ? null : _signUp,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF00D4AA), Color(0xFF00A884)]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: const Color(0xFF00D4AA).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 6))],
          ),
          child: Center(
            child: _loading
                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF0A0E1A)))
                : const Text('Create Account', style: TextStyle(color: Color(0xFF0A0E1A), fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('Already have an account?', style: TextStyle(color: Color(0xFF8B9EC7), fontSize: 14)),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Sign In', style: TextStyle(color: Color(0xFF00D4AA), fontWeight: FontWeight.w700, fontSize: 14)),
        ),
      ]),
      const SizedBox(height: 32),
    ],
  );

  Widget _verificationView() => SizedBox.expand(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // ── Animated Email Icon ──────────────────
          Container(
            width: 110, height: 110,
            decoration: BoxDecoration(
              color: const Color(0xFF00D4AA).withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF00D4AA).withOpacity(0.4), width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00D4AA).withOpacity(0.15),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Center(
              child: Text('📧', style: TextStyle(fontSize: 52)),
            ),
          ),
          const SizedBox(height: 32),

          // ── Title ───────────────────────────────
          const Text(
            'Verify your Email',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),

          // ── Email badge ─────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF00D4AA).withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF00D4AA).withOpacity(0.4)),
            ),
            child: Text(
              _emailCtrl.text,
              style: const TextStyle(
                color: Color(0xFF00D4AA),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'A verification link has been sent to your email.\nPlease check your inbox and click the link.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: const Color(0xFF8B9EC7),
              fontSize: 14,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 40),

          // ── Sign In Button ──────────────────────
          GestureDetector(
            onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: Container(
              width: double.infinity,
              height: 54,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF00D4AA), Color(0xFF00A884)]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00D4AA).withOpacity(0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'Go to Sign In',
                  style: TextStyle(
                    color: Color(0xFF0A0E1A),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Resend Button ───────────────────────
          GestureDetector(
            onTap: () async {
              await AuthService.resendVerification();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Verification email resent!'),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                ));
              }
            },
            child: Container(
              width: double.infinity,
              height: 54,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.3)),
              ),
              child: const Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.refresh_rounded, color: Color(0xFF00D4AA), size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Resend Email',
                      style: TextStyle(
                        color: Color(0xFF00D4AA),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  // Dark themed text field
  Widget _darkField(TextEditingController c, String label, IconData icon,
      {TextInputType? type, bool obscure = false}) =>
      TextField(
        controller: c,
        keyboardType: type,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: label,
          hintStyle: const TextStyle(color: Color(0xFF4A5568), fontSize: 14),
          prefixIcon: Icon(icon, color: const Color(0xFF4A5568), size: 20),
          filled: true,
          fillColor: const Color(0xFF111827),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF1E2D40)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF1E2D40)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF00D4AA), width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      );

  // Dark themed password field with toggle
  Widget _darkPasswordField() => TextField(
    controller: _passCtrl,
    obscureText: _obscure,
    style: const TextStyle(color: Colors.white, fontSize: 14),
    decoration: InputDecoration(
      hintText: 'Password',
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 14),
      prefixIcon: const Icon(Icons.lock_outlined, color: Color(0xFF4A5568), size: 20),
      suffixIcon: IconButton(
        icon: Icon(
          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: const Color(0xFF4A5568), size: 20,
        ),
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
      filled: true,
      fillColor: const Color(0xFF111827),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF1E2D40)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF1E2D40)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF00D4AA), width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
  );
}