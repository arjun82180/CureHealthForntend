import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/theme.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen>
    with SingleTickerProviderStateMixin {
  final _nameCtrl   = TextEditingController();
  final _ageCtrl    = TextEditingController();
  final _phoneCtrl  = TextEditingController();
  final _cityCtrl   = TextEditingController();
  String? _gender;
  bool _loading     = false;
  bool _saving      = false;
  String? _error;
  String? _success;

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<double>   _slideAnim;

  final _genders = ['Male', 'Female', 'Other'];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..forward();
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<double>(begin: 30, end: 0).animate(
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _loadData();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final user = FirebaseAuth.instance.currentUser!;

      _nameCtrl.text = user.displayName ?? '';


      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      if (data != null) {
        _ageCtrl.text   = (data['age']   ?? '').toString();
        _phoneCtrl.text = data['phone']  ?? '';
        _cityCtrl.text  = data['city']   ?? '';
        _gender         = data['gender'];
      }
    } catch (e) {
      debugPrint('Load error: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    // Validation
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Naam khali nahi ho sakta');
      return;
    }
    final age = _ageCtrl.text.trim().isEmpty
        ? null
        : int.tryParse(_ageCtrl.text.trim());
    if (_ageCtrl.text.trim().isNotEmpty && (age == null || age < 1 || age > 120)) {
      setState(() => _error = 'Sahi age enter karo (1-120)');
      return;
    }

    setState(() { _saving = true; _error = null; _success = null; });
    try {
      final user = FirebaseAuth.instance.currentUser!;


      await user.updateDisplayName(_nameCtrl.text.trim());
      await user.reload();


      final updateData = <String, dynamic>{
        'name':      _nameCtrl.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (age != null)                     updateData['age']    = age;
      if (_gender != null)                 updateData['gender'] = _gender;
      if (_phoneCtrl.text.trim().isNotEmpty) updateData['phone'] = _phoneCtrl.text.trim();
      if (_cityCtrl.text.trim().isNotEmpty)  updateData['city']  = _cityCtrl.text.trim();

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(updateData, SetOptions(merge: true));

      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() { _saving = false; _success = 'Profile update ho gaya! ✅'; });


      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) Navigator.pop(context, true);
      });
    } catch (e) {
      setState(() { _saving = false; _error = 'Error: $e'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: AppColors.textWhite, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Edit Profile',
            style: TextStyle(
                color: AppColors.textWhite,
                fontSize: 18,
                fontWeight: FontWeight.w800)),
        actions: [
          // Save button appbar mein
          _saving
              ? const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: SizedBox(
              width: 20, height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.primary),
            ),
          )
              : TextButton(
            onPressed: _save,
            child: const Text('Save',
                style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15)),
          ),
        ],
      ),
      body: _loading
          ? const Center(
          child: CircularProgressIndicator(color: AppColors.primary))
          : AnimatedBuilder(
        animation: _animCtrl,
        builder: (_, __) => Transform.translate(
          offset: Offset(0, _slideAnim.value),
          child: Opacity(
            opacity: _fadeAnim.value,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // ── Avatar ──────────────────────────
                  Center(child: _buildAvatar()),
                  const SizedBox(height: 28),

                  // ── Success/Error ───────────────────
                  if (_success != null) ...[
                    _infoBox(_success!, AppColors.primary, Icons.check_circle_rounded),
                    const SizedBox(height: 16),
                  ],
                  if (_error != null) ...[
                    _infoBox(_error!, AppColors.danger, Icons.error_outline_rounded),
                    const SizedBox(height: 16),
                  ],

                  // ── Section: Basic Info ─────────────
                  _sectionLabel('BASIC INFO'),
                  const SizedBox(height: 12),

                  _buildField(
                    label: 'Full Name',
                    controller: _nameCtrl,
                    hint: 'Enter your name ',
                    icon: Icons.person_outline_rounded,
                  ),
                  const SizedBox(height: 14),

                  _buildField(
                    label: 'Age',
                    controller: _ageCtrl,
                    hint: 'Enter your age',
                    icon: Icons.cake_outlined,
                    inputType: TextInputType.number,
                    formatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                  const SizedBox(height: 14),

                  // Gender
                  Text('Gender',
                      style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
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
                            margin: EdgeInsets.only(
                                right: g != 'Other' ? 8 : 0),
                            height: 50,
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.primaryGlow
                                  : AppColors.bgCard,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: active
                                    ? AppColors.primary
                                    : AppColors.bgCardBorder,
                                width: active ? 1.5 : 1,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                g == 'Male'   ? '👨 Male'
                                    : g == 'Female' ? '👩 Female'
                                    : '🧑 Other',
                                style: TextStyle(
                                  color: active
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                  fontSize: 12,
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

                  const SizedBox(height: 24),

                  // ── Section: Contact Info ───────────
                  _sectionLabel('CONTACT INFO'),
                  const SizedBox(height: 12),

                  _buildField(
                    label: 'Phone Number',
                    controller: _phoneCtrl,
                    hint: 'Enter your phone number',
                    icon: Icons.phone_outlined,
                    inputType: TextInputType.phone,
                  ),
                  const SizedBox(height: 14),

                  _buildField(
                    label: 'City',
                    controller: _cityCtrl,
                    hint: 'Enter your city',
                    icon: Icons.location_city_outlined,
                    inputType: TextInputType.text,
                  ),

                  const SizedBox(height: 28),

                  // ── Read-only: Email ─────────────────
                  _sectionLabel('ACCOUNT INFO'),
                  const SizedBox(height: 12),
                  _readOnlyField(
                    label: 'Email',
                    value: FirebaseAuth.instance.currentUser?.email ?? '',
                    icon: Icons.email_outlined,
                    note: 'Email not change',
                  ),

                  const SizedBox(height: 28),

                  // ── Save Button ─────────────────────
                  GestureDetector(
                    onTap: _saving ? null : _save,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: _saving
                            ? null
                            : const LinearGradient(
                          colors: [
                            AppColors.primary,
                            Color(0xFF00A882)
                          ],
                        ),
                        color: _saving ? AppColors.bgCardLight : null,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: _saving
                            ? null
                            : [
                          BoxShadow(
                              color: AppColors.primaryGlow,
                              blurRadius: 20,
                              offset: const Offset(0, 6))
                        ],
                      ),
                      child: Center(
                        child: _saving
                            ? const SizedBox(
                          width: 22, height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.bg),
                        )
                            : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.save_rounded,
                                color: AppColors.bg, size: 20),
                            SizedBox(width: 8),
                            Text('Save Changes',
                                style: TextStyle(
                                    color: AppColors.bg,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800)),
                          ],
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
    );
  }

  // ── Avatar widget ──────────────────────────────────────────
  Widget _buildAvatar() {
    final user = FirebaseAuth.instance.currentUser;
    return Stack(
      children: [
        Container(
          width: 90, height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary]),
            boxShadow: [
              BoxShadow(color: AppColors.primaryGlow, blurRadius: 20)
            ],
          ),
          child: user?.photoURL != null
              ? ClipOval(
              child: Image.network(user!.photoURL!, fit: BoxFit.cover))
              : Center(
            child: Text(
              (user?.displayName?.isNotEmpty == true
                  ? user!.displayName![0]
                  : 'U')
                  .toUpperCase(),
              style: const TextStyle(
                  fontSize: 36,
                  color: AppColors.bg,
                  fontWeight: FontWeight.w900),
            ),
          ),
        ),
        // Edit icon badge
        Positioned(
          bottom: 0, right: 0,
          child: Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.bg, width: 2),
            ),
            child: const Icon(Icons.edit_rounded,
                color: AppColors.bg, size: 14),
          ),
        ),
      ],
    );
  }

  // ── Section label ──────────────────────────────────────────
  Widget _sectionLabel(String label) => Text(
    label,
    style: const TextStyle(
      color: AppColors.textMuted,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
    ),
  );

  // ── Editable field ─────────────────────────────────────────
  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? inputType,
    List<TextInputFormatter>? formatters,
  }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: inputType,
          inputFormatters: formatters,
          style: const TextStyle(color: AppColors.textWhite, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppColors.textMuted, size: 18),
            filled: true,
            fillColor: AppColors.bgCard,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.bgCardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.bgCardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
              const BorderSide(color: AppColors.primary, width: 1.5),
            ),
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
        ),
      ]);

  // ── Read-only field ────────────────────────────────────────
  Widget _readOnlyField({
    required String label,
    required String value,
    required IconData icon,
    String? note,
  }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.bgCardLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.bgCardBorder),
          ),
          child: Row(children: [
            Icon(icon, color: AppColors.textMuted, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 14)),
            ),
            if (note != null)
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(note,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 10)),
              ),
          ]),
        ),
      ]);

  // ── Info/Error box ─────────────────────────────────────────
  Widget _infoBox(String msg, Color color, IconData icon) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withOpacity(0.3)),
    ),
    child: Row(children: [
      Icon(icon, color: color, size: 16),
      const SizedBox(width: 10),
      Expanded(
          child: Text(msg,
              style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w500))),
    ]),
  );
}