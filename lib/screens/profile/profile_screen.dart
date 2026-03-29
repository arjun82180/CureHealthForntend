import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import '../../utils/theme.dart';
import '../auth/login_screen.dart';
import '../premium/premium_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bgCard,
        title: const Text('Profile',
            style: TextStyle(color: AppColors.textWhite, fontWeight: FontWeight.w800, fontSize: 22)),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.primaryGlow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primary.withOpacity(0.4)),
              ),
              child: const Icon(Icons.edit_rounded, color: AppColors.primary, size: 16),
            ),
            onPressed: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const EditProfileScreen()),
              );
              if (updated == true && mounted) setState(() {});
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [

          // ── Avatar Card ──────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0D2137), Color(0xFF0A1628)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.primary.withOpacity(0.2)),
              boxShadow: [BoxShadow(color: AppColors.primaryGlow, blurRadius: 20, offset: const Offset(0, 6))],
            ),
            child: Row(children: [
              // Avatar
              Container(
                width: 66, height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [AppColors.primary, AppColors.secondary]),
                  boxShadow: [BoxShadow(color: AppColors.primaryGlow, blurRadius: 12)],
                ),
                child: user?.photoURL != null
                    ? ClipOval(child: Image.network(user!.photoURL!, fit: BoxFit.cover))
                    : Center(
                  child: Text(
                    (user?.displayName?.isNotEmpty == true
                        ? user!.displayName![0]
                        : 'U')
                        .toUpperCase(),
                    style: const TextStyle(
                        fontSize: 28, color: AppColors.bg, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user?.displayName ?? 'User',
                    style: const TextStyle(color: AppColors.textWhite, fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(user?.email ?? '',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 8),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: user?.emailVerified == true
                          ? AppColors.primary.withOpacity(0.15)
                          : AppColors.warning.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: user?.emailVerified == true
                            ? AppColors.primary.withOpacity(0.4)
                            : AppColors.warning.withOpacity(0.4),
                      ),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(
                        user?.emailVerified == true
                            ? Icons.verified_rounded
                            : Icons.warning_amber_rounded,
                        size: 12,
                        color: user?.emailVerified == true ? AppColors.primary : AppColors.warning,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        user?.emailVerified == true ? 'Verified' : 'Not Verified',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: user?.emailVerified == true ? AppColors.primary : AppColors.warning,
                        ),
                      ),
                    ]),
                  ),
                ]),
              ])),
            ]),
          ),
          const SizedBox(height: 16),

          // ── Stats ────────────────────────────────────────
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user?.uid)
                .snapshots(),
            builder: (context, snap) {
              final d = snap.data?.data() as Map<String, dynamic>?;
              final total = d?['totalChecks'] ?? 0;
              final createdAt = d?['createdAt'] as Timestamp?;
              final days = createdAt != null
                  ? DateTime.now().difference(createdAt.toDate()).inDays
                  : 0;
              return Row(children: [
                _StatCard(
                  value: '$total',
                  label: 'Total Checks',
                  icon: Icons.monitor_heart_rounded,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                _StatCard(
                  value: '$days',
                  label: 'Days Active',
                  icon: Icons.calendar_month_rounded,
                  color: AppColors.secondary,
                ),
                const SizedBox(width: 10),
                _StatCard(
                  value: user?.emailVerified == true ? 'Yes' : 'No',
                  label: 'Verified',
                  icon: Icons.verified_rounded,
                  color: user?.emailVerified == true ? AppColors.success : AppColors.warning,
                ),
              ]);
            },
          ),
          const SizedBox(height: 16),

          // ── Premium Banner ───────────────────────────────
          GestureDetector(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const PremiumScreen())),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A1040), Color(0xFF0D1B2A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFB800).withOpacity(0.4)),
                boxShadow: [BoxShadow(color: const Color(0xFFFFB800).withOpacity(0.1), blurRadius: 12)],
              ),
              child: Row(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB800).withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(child: Icon(Icons.workspace_premium, color: Color(0xFFFFB800), size: 22)),
                ),
                const SizedBox(width: 12),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Upgrade to Premium', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                  Text('Unlock unlimited checks & AI features', style: TextStyle(color: Color(0xFFFFB800), fontSize: 12)),
                ])),
                const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFFFFB800), size: 14),
              ]),
            ),
          ),
          const SizedBox(height: 16),

          // ── Settings Options ─────────────────────────────
          GestureDetector(
            onTap: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const EditProfileScreen()),
              );
              if (updated == true && mounted) setState(() {});
            },
            child: _OptionTile(icon: Icons.person_outlined, label: 'Edit Profile', subtitle: 'Naam, age, gender update karo', color: AppColors.primary),
          ),
          _OptionTile(icon: Icons.notifications_outlined, label: 'Notifications', subtitle: 'Manage alerts', color: const Color(0xFF8B5CF6)),
          _OptionTile(icon: Icons.privacy_tip_outlined, label: 'Privacy Policy', color: const Color(0xFF10B981)),
          _OptionTile(icon: Icons.info_outlined, label: 'About App', subtitle: 'CureHealth v1.0.0', color: AppColors.info),

          // ── Logout Option Tile ────────────────────────────
          GestureDetector(
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  backgroundColor: AppColors.bgCard,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: const Text('Logout?', style: TextStyle(color: AppColors.textWhite, fontWeight: FontWeight.w800)),
                  content: const Text('Are you want to logout ?', style: TextStyle(color: AppColors.textSecondary)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Logout', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await AuthService.signOut();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (_) => false,
                  );
                }
              }
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.danger.withOpacity(0.25)),
              ),
              child: ListTile(
                leading: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.logout_rounded, color: AppColors.danger, size: 20),
                ),
                title: const Text('Logout',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.danger)),

                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: AppColors.danger),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Disclaimer ───────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.warning.withOpacity(0.25)),
            ),


      ),
        ] ),
    ),
    );
  }
}

// ── Stat Card ─────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String value, label;
  final IconData icon;
  final Color color;
  const _StatCard({required this.value, required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [BoxShadow(color: color.withOpacity(0.06), blurRadius: 8)],
      ),
      child: Column(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted), textAlign: TextAlign.center),
      ]),
    ),
  );
}

// ── Option Tile ───────────────────────────────────────────────
class _OptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color color;
  const _OptionTile({required this.icon, required this.label, this.subtitle, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(
      color: AppColors.bgCard,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.bgCardBorder),
    ),
    child: ListTile(
      leading: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textWhite)),
      subtitle: subtitle != null
          ? Text(subtitle!, style: const TextStyle(fontSize: 11, color: AppColors.textMuted))
          : null,
      trailing: Icon(Icons.arrow_forward_ios_rounded, size: 13, color: AppColors.textMuted),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}