import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/theme.dart';
import '../../utils/logo_asset.dart';
import '../home/home_screen.dart';

// ═══════════════════════════════════════════════════════════════
//  CureHealth — ONBOARDING SCREEN
//  Google login ke baad personal details fill karne ka screen
// ═══════════════════════════════════════════════════════════════

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final _nameCtrl = TextEditingController();
  final _ageCtrl  = TextEditingController();
  String? _gender;
  bool _loading = false;
  String? _error;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<double> _slideAnim;

  final _genders = ['Male', 'Female', 'Other'];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..forward();
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<double>(begin: 40, end: 0).animate(
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    // Google se jo naam aaya ho woh pre-fill karo
    final user = FirebaseAuth.instance.currentUser;
    if (user?.displayName != null && user!.displayName!.isNotEmpty) {
      _nameCtrl.text = user.displayName!;
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndContinue() async {
    // Validation
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Apna naam enter karo');
      return;
    }
    if (_ageCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Apni age enter karo');
      return;
    }
    final age = int.tryParse(_ageCtrl.text.trim());
    if (age == null || age < 1 || age > 120) {
      setState(() => _error = 'Sahi age enter karo');
      return;
    }
    if (_gender == null) {
      setState(() => _error = 'Gender select karo');
      return;
    }

    setState(() { _loading = true; _error = null; });

    try {
      final user = FirebaseAuth.instance.currentUser!;

      // Firebase Auth mein displayName update karo
      await user.updateDisplayName(_nameCtrl.text.trim());

      // Firestore mein save karo
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'name':        _nameCtrl.text.trim(),
        'age':         age,
        'gender':      _gender,
        'email':       user.email,
        'photoURL':    user.photoURL,
        'onboarded':   true,
        'totalChecks': 0,
        'createdAt':   FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
            (_) => false,
      );
    } catch (e) {
      setState(() {
        _error = 'Error: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AnimatedBuilder(
        animation: _animCtrl,
        builder: (_, __) => SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Transform.translate(
              offset: Offset(0, _slideAnim.value),
              child: Opacity(
                opacity: _fadeAnim.value,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 32),

                    // ── Top Logo + Welcome ──────────────────
                    Center(
                      child: Column(children: [
                        // App logo — splash jaisa
                        Container(
                          width: 80, height: 80,
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.5),
                                blurRadius: 30, spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Image.memory(kLogoBytes, fit: BoxFit.contain),
                        ),
                        const SizedBox(height: 20),

                        // Google profile photo agar ho
                        if (user?.photoURL != null) ...[
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.primary, width: 2.5),
                              boxShadow: [BoxShadow(color: AppColors.primaryGlow, blurRadius: 16)],
                            ),
                            child: CircleAvatar(
                              radius: 36,
                              backgroundImage: NetworkImage(user!.photoURL!),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        const Text(
                          'Welcome! 👋',
                          style: TextStyle(
                            color: AppColors.textWhite,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          user?.email ?? '',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Fill in your details so we\ncan help you better',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ]),
                    ),

                    const SizedBox(height: 36),

                    // ── Error box ───────────────────────────
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.error_outline_rounded,
                              color: AppColors.danger, size: 16),
                          const SizedBox(width: 10),
                          Expanded(child: Text(_error!,
                              style: const TextStyle(color: AppColors.danger, fontSize: 13))),
                        ]),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // ── Full Name ───────────────────────────
                    _fieldLabel('FULL NAME'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _nameCtrl,
                      hint: 'Enter your full name',
                      icon: Icons.person_outline_rounded,
                      inputType: TextInputType.name,
                    ),
                    const SizedBox(height: 20),

                    // ── Age ────────────────────────────────
                    _fieldLabel('AGE'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _ageCtrl,
                      hint: 'Enter your age',
                      icon: Icons.cake_outlined,
                      inputType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                    const SizedBox(height: 20),

                    // ── Gender ─────────────────────────────
                    _fieldLabel('GENDER'),
                    const SizedBox(height: 8),
                    Row(
                      children: _genders.map((g) {
                        final active = _gender == g;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _gender = g);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: const EdgeInsets.only(right: 8),
                              height: 52,
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.primaryGlow
                                    : AppColors.bgCard,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: active
                                      ? AppColors.primary
                                      : AppColors.bgCardBorder,
                                  width: active ? 1.5 : 1,
                                ),
                                boxShadow: active
                                    ? [BoxShadow(
                                    color: AppColors.primaryGlow,
                                    blurRadius: 10)]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  g == 'Male' ? '👨 Male'
                                      : g == 'Female' ? '👩 Female'
                                      : '🧑 Other',
                                  style: TextStyle(
                                    color: active
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                    fontSize: 13,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 40),

                    // ── Continue Button ─────────────────────
                    GestureDetector(
                      onTap: _loading ? null : _saveAndContinue,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, Color(0xFF00A882)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryGlow,
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Center(
                          child: _loading
                              ? const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.bg,
                            ),
                          )
                              : const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Continue',
                                style: TextStyle(
                                  color: AppColors.bg,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_rounded,
                                  color: AppColors.bg, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ── Skip option ─────────────────────────
                    Center(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                                builder: (_) => const HomeScreen()),
                                (_) => false,
                          );
                        },
                        child: const Text(
                          'Skip for now, fill later',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) => Text(
    label,
    style: const TextStyle(
      color: AppColors.textMuted,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
    ),
  );

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? inputType,
    List<TextInputFormatter>? inputFormatters,
  }) =>
      TextField(
        controller: controller,
        keyboardType: inputType,
        inputFormatters: inputFormatters,
        style: const TextStyle(color: AppColors.textWhite, fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20),
          filled: true,
          fillColor: AppColors.bgCard,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.bgCardBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.bgCardBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
      );
}