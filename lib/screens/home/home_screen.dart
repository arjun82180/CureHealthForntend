import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/theme.dart';
import '../symptom/symptom_checker_screen.dart';
import '../chat/chat_screen.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';
import '../premium/premium_screen.dart';



class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _tab = 0;

  // Entry animation
  late final AnimationController _entryCtrl;

  // Tab switch animation
  late final AnimationController _tabCtrl;
  late final Animation<double> _tabFade;

  final _screens = const [
    _HomeTab(),
    SymptomCheckerScreen(),
    ChatScreen(),
    HistoryScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..forward();
    _tabCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 220));
    _tabFade = CurvedAnimation(parent: _tabCtrl, curve: Curves.easeOut);
    _tabCtrl.value = 1.0;
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _switchTab(int i) async {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    await _tabCtrl.reverse();
    setState(() => _tab = i);
    _tabCtrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBody: true,
      body: FadeTransition(
        opacity: _tabFade,
        child: IndexedStack(index: _tab, children: _screens),
      ),
      bottomNavigationBar: _GlassBottomNav(
        current: _tab,
        onTap: _switchTab,
        entryCtrl: _entryCtrl,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  GLASS BOTTOM NAV
// ─────────────────────────────────────────────────────────────
class _GlassBottomNav extends StatelessWidget {
  final int current;
  final Future<void> Function(int) onTap;
  final AnimationController entryCtrl;
  const _GlassBottomNav({
    required this.current,
    required this.onTap,
    required this.entryCtrl,
  });

  static const _items = [
    (icon: Icons.home_rounded,             label: 'Home'),
    (icon: Icons.health_and_safety_rounded, label: 'Check'),
    (icon: Icons.chat_bubble_rounded,       label: 'AI Chat'),
    (icon: Icons.history_rounded,           label: 'History'),
    (icon: Icons.person_rounded,            label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: entryCtrl,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, 80 * (1 - entryCtrl.value)),
        child: Opacity(
          opacity: entryCtrl.value,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF080E18).withOpacity(0.92),
              border: Border(
                  top: BorderSide(
                      color: AppColors.primary.withOpacity(0.08), width: 1)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.6),
                    blurRadius: 32,
                    offset: const Offset(0, -8)),
                BoxShadow(
                    color: AppColors.primary.withOpacity(0.04),
                    blurRadius: 20,
                    offset: const Offset(0, -4)),
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 62,
                child: Row(
                  children: List.generate(_items.length, (i) {
                    final active = i == current;
                    final isCenter = i == 2;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => onTap(i),
                        behavior: HitTestBehavior.opaque,
                        child: isCenter
                            ? _CenterNavItem(active: active, icon: _items[i].icon)
                            : _NavItem(
                          active: active,
                          icon: _items[i].icon,
                          label: _items[i].label,
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CenterNavItem extends StatefulWidget {
  final bool active;
  final IconData icon;
  const _CenterNavItem({required this.active, required this.icon});

  @override
  State<_CenterNavItem> createState() => _CenterNavItemState();
}

class _CenterNavItemState extends State<_CenterNavItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);
  }

  @override
  void dispose() { _pulse.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, __) => Center(
        child: Stack(alignment: Alignment.center, children: [
          if (widget.active)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 56 + _pulse.value * 8,
              height: 56 + _pulse.value * 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary
                    .withOpacity(0.08 + 0.04 * _pulse.value),
              ),
            ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: widget.active
                  ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, Color(0xFF009E77)])
                  : null,
              color: widget.active ? null : const Color(0xFF111C28),
              border: widget.active
                  ? null
                  : Border.all(color: AppColors.bgCardBorder),
              boxShadow: widget.active
                  ? [
                BoxShadow(
                    color: AppColors.primary.withOpacity(0.4),
                    blurRadius: 16,
                    spreadRadius: 1),
              ]
                  : null,
            ),
            child: Icon(widget.icon,
                color: widget.active ? AppColors.bg : AppColors.textMuted,
                size: 22),
          ),
        ]),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final bool active;
  final IconData icon;
  final String label;
  const _NavItem(
      {required this.active, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: active ? 42 : 34,
        height: active ? 30 : 26,
        decoration: BoxDecoration(
          color: active ? AppColors.primary.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon,
            color: active ? AppColors.primary : AppColors.textMuted,
            size: 19),
      ),
      const SizedBox(height: 2),
      AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 200),
        style: TextStyle(
          color: active ? AppColors.primary : AppColors.textMuted,
          fontSize: 9.5,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          letterSpacing: 0.2,
        ),
        child: Text(label),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────
//  HOME TAB
// ─────────────────────────────────────────────────────────────
class _HomeTab extends StatefulWidget {
  const _HomeTab();

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> with TickerProviderStateMixin {
  // Stagger controllers
  late final AnimationController _staggerCtrl;
  late final List<Animation<double>> _itemFades;
  late final List<Animation<double>> _itemSlides;

  // Hero float
  late final AnimationController _floatCtrl;
  late final Animation<double> _floatAnim;

  // Ambient glow pulse
  late final AnimationController _glowCtrl;
  late final Animation<double> _glowAnim;

  // ECG running
  late final AnimationController _ecgCtrl;

  static const _staggerCount = 6; // header, hero, stats, actions, tips, tips

  @override
  void initState() {
    super.initState();

    // Stagger — each item appears 100ms after previous
    _staggerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _itemFades = List.generate(
      _staggerCount,
          (i) => Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
        parent: _staggerCtrl,
        curve: Interval(i * 0.12, (i * 0.12 + 0.4).clamp(0.0, 1.0),
            curve: Curves.easeOut),
      )),
    );
    _itemSlides = List.generate(
      _staggerCount,
          (i) => Tween<double>(begin: 28.0, end: 0.0).animate(CurvedAnimation(
        parent: _staggerCtrl,
        curve: Interval(i * 0.12, (i * 0.12 + 0.4).clamp(0.0, 1.0),
            curve: Curves.easeOutCubic),
      )),
    );

    // Hero subtle float
    _floatCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 3))
      ..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -4.0, end: 4.0).animate(
        CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));

    // Ambient glow breathe
    _glowCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 4))
      ..repeat(reverse: true);
    _glowAnim = Tween<double>(begin: 0.7, end: 1.0).animate(
        CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));

    // ECG running animation
    _ecgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 3))
      ..repeat();

    // Start stagger with slight delay
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _staggerCtrl.forward();
    });
  }

  @override
  void dispose() {
    _staggerCtrl.dispose();
    _floatCtrl.dispose();
    _glowCtrl.dispose();
    _ecgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    final emoji = hour < 12 ? '☀️' : hour < 17 ? '👋' : '🌙';
    final firstName = user?.displayName?.split(' ').first ?? 'there';

    return AnimatedBuilder(
      animation: Listenable.merge(
          [_staggerCtrl, _floatCtrl, _glowCtrl, _ecgCtrl]),
      builder: (_, __) => Stack(children: [
        // Ambient background glow
        Positioned(
          top: -80, left: -60, right: -60,
          child: Container(
            height: 320,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  AppColors.primary
                      .withOpacity(0.07 * _glowAnim.value),
                  Colors.transparent,
                ],
                radius: 0.7,
              ),
            ),
          ),
        ),

        SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              // ── Header ──────────────────────────────────
              SliverToBoxAdapter(
                child: _staggerItem(
                  0,
                  Padding(
                    padding:
                    const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Text('$greeting $emoji ',
                                    style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500)),
                              ]),
                              const SizedBox(height: 3),
                              Text(
                                firstName,
                                style: const TextStyle(
                                  color: AppColors.textWhite,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.8,
                                  height: 1.1,
                                ),
                              ),
                            ]),
                      ),
                      // Avatar
                      GestureDetector(
                        onTap: () {},
                        child: Container(
                          width: 42, height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [AppColors.primary, Color(0xFF009E77)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary
                                    .withOpacity(0.3 * _glowAnim.value),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              (user?.displayName?.isNotEmpty == true
                                  ? user!.displayName![0]
                                  : 'U')
                                  .toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xFF020810),
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Premium badge
                      GestureDetector(
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const PremiumScreen())),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [Color(0xFF2A1F00), Color(0xFF181000)]),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: const Color(0xFFFFB020)
                                    .withOpacity(0.4)),
                            boxShadow: [
                              BoxShadow(
                                  color: const Color(0xFFFFB020)
                                      .withOpacity(0.12 * _glowAnim.value),
                                  blurRadius: 12),
                            ],
                          ),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.workspace_premium_rounded,
                                color: Color(0xFFFFB020), size: 13),
                            SizedBox(width: 4),
                            Text('PRO',
                                style: TextStyle(
                                    color: Color(0xFFFFB020),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6)),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // ── Hero card (floating) ─────────────────────
              SliverToBoxAdapter(
                child: _staggerItem(
                  1,
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Transform.translate(
                      offset: Offset(0, _floatAnim.value),
                      child: _HeroCard(
                        glowAnim: _glowAnim,
                        ecgCtrl: _ecgCtrl,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                const SymptomCheckerScreen())),
                      ),
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // ── Stats row ────────────────────────────────
              SliverToBoxAdapter(
                child: _staggerItem(
                  2,
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .doc(user?.uid)
                          .snapshots(),
                      builder: (_, snap) {
                        final d =
                        snap.data?.data() as Map<String, dynamic>?;
                        final total = d?['totalChecks'] ?? 0;
                        final createdAt = d?['createdAt'];
                        final days = createdAt != null
                            ? DateTime.now()
                            .difference(createdAt.toDate())
                            .inDays
                            : 0;
                        return Row(children: [
                          _StatCard(
                            value: '$total',
                            label: 'Checks',
                            icon: Icons.bar_chart_rounded,
                            color: AppColors.primary,
                            glow: _glowAnim.value,
                          ),
                          const SizedBox(width: 10),
                          _StatCard(
                            value: 'Cure',
                            label: 'AI Engine',
                            icon: Icons.bolt_rounded,
                            color: const Color(0xFFFFB020),
                            glow: _glowAnim.value,
                          ),
                          const SizedBox(width: 10),
                          _StatCard(
                            value: '${days}d',
                            label: 'Active',
                            icon: Icons.favorite_rounded,
                            color: const Color(0xFFFF6B9D),
                            glow: _glowAnim.value,
                          ),
                        ]);
                      },
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 26)),

              // ── Quick actions heading ────────────────────
              SliverToBoxAdapter(
                child: _staggerItem(
                  3,
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(children: [
                      const Text('Quick Actions',
                          style: TextStyle(
                              color: AppColors.textWhite,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: AppColors.primary.withOpacity(0.2)),
                        ),
                        child: const Text('All →',
                            style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                      ),
                    ]),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              // ── Action grid ──────────────────────────────
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid(
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.55,
                  ),
                  delegate: SliverChildListDelegate([
                    _staggerItem(
                      3,
                      _RippleActionCard(
                        icon: Icons.health_and_safety_rounded,
                        title: 'Symptom',
                        subtitle: 'Checker',
                        color: AppColors.primary,
                        delay: 0,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                const SymptomCheckerScreen())),
                      ),
                    ),
                    _staggerItem(
                      3,
                      _RippleActionCard(
                        icon: Icons.smart_toy_rounded,
                        title: 'AI Health',
                        subtitle: 'Chat',
                        color: const Color(0xFF4C9EFF),
                        delay: 1,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ChatScreen())),
                      ),
                    ),
                    _staggerItem(
                      4,
                      _RippleActionCard(
                        icon: Icons.history_rounded,
                        title: 'Health',
                        subtitle: 'History',
                        color: const Color(0xFF9B6FFF),
                        delay: 2,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const HistoryScreen())),
                      ),
                    ),
                    _staggerItem(
                      4,
                      _RippleActionCard(
                        icon: Icons.workspace_premium_rounded,
                        title: 'Go',
                        subtitle: 'Premium',
                        color: const Color(0xFFFFB020),
                        delay: 3,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const PremiumScreen())),
                      ),
                    ),
                  ]),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 26)),

              // ── Daily tips ───────────────────────────────
              SliverToBoxAdapter(
                child: _staggerItem(
                  5,
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text('Daily Tips',
                        style: TextStyle(
                            color: AppColors.textWhite,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4)),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: _staggerItem(
                  5,
                  SizedBox(
                    height: 128,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding:
                      const EdgeInsets.symmetric(horizontal: 20),
                      children: const [
                        _TipCard(
                            emoji: '💧',
                            title: 'Hydration',
                            tip: '8 glasses of water daily',
                            color: Color(0xFF4C9EFF)),
                        _TipCard(
                            emoji: '🏃',
                            title: 'Exercise',
                            tip: '30 min walk improves heart',
                            color: AppColors.primary),
                        _TipCard(
                            emoji: '😴',
                            title: 'Sleep',
                            tip: '7–8 hours for recovery',
                            color: Color(0xFF9B6FFF)),
                        _TipCard(
                            emoji: '🥗',
                            title: 'Nutrition',
                            tip: 'More greens, less sugar',
                            color: Color(0xFFFFB020)),
                        _TipCard(
                            emoji: '🧘',
                            title: 'Mindfulness',
                            tip: 'Reduce stress daily',
                            color: Color(0xFFFF6B9D)),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom nav padding
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _staggerItem(int index, Widget child) {
    return Transform.translate(
      offset: Offset(0, _itemSlides[index].value),
      child: Opacity(opacity: _itemFades[index].value, child: child),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  HERO CARD with live ECG + pulse rings
// ─────────────────────────────────────────────────────────────
class _HeroCard extends StatefulWidget {
  final Animation<double> glowAnim;
  final AnimationController ecgCtrl;
  final VoidCallback onTap;
  const _HeroCard({
    required this.glowAnim,
    required this.ecgCtrl,
    required this.onTap,
  });

  @override
  State<_HeroCard> createState() => _HeroCardState();
}

class _HeroCardState extends State<_HeroCard>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: AnimatedBuilder(
          animation: Listenable.merge([widget.glowAnim, widget.ecgCtrl]),
          builder: (_, __) => Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF071C14), Color(0xFF030E09)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                  color: AppColors.primary
                      .withOpacity(0.2 + 0.1 * widget.glowAnim.value)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary
                      .withOpacity(0.18 * widget.glowAnim.value),
                  blurRadius: 40,
                  offset: const Offset(0, 12),
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(children: [
                // BG glow blob top right
                Positioned(
                  right: -40, top: -40,
                  child: Container(
                    width: 200, height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        AppColors.primary.withOpacity(
                            0.10 * widget.glowAnim.value),
                        Colors.transparent,
                      ]),
                    ),
                  ),
                ),

                // Live ECG watermark
                Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: SizedBox(
                    height: 50,
                    child: CustomPaint(
                      painter: _LiveEcgPainter(
                          t: widget.ecgCtrl.value),
                    ),
                  ),
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: AppColors.primary.withOpacity(0.3)),
                        ),
                        child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome_rounded,
                                  color: AppColors.primary, size: 10),
                              SizedBox(width: 5),
                              Text('AI POWERED',
                                  style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.0)),
                            ]),
                      ),
                      const SizedBox(height: 14),

                      // Title
                      const Text(
                        'How are you\nfeeling today?',
                        style: TextStyle(
                          color: AppColors.textWhite,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // CTA button
                      Row(children: [
                        _PulseButton(
                          label: 'Check Symptoms',
                          glowAnim: widget.glowAnim,
                          onTap: widget.onTap,
                        ),
                        const Spacer(),
                        // Pulse ring
                        _PulseRings(glowAnim: widget.glowAnim),
                      ]),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _PulseButton extends StatefulWidget {
  final String label;
  final Animation<double> glowAnim;
  final VoidCallback onTap;
  const _PulseButton(
      {required this.label,
        required this.glowAnim,
        required this.onTap});

  @override
  State<_PulseButton> createState() => _PulseButtonState();
}

class _PulseButtonState extends State<_PulseButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedBuilder(
        animation: widget.glowAnim,
        builder: (_, __) => AnimatedScale(
          scale: _pressed ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 18, vertical: 11),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFF00A882)],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(
                      0.4 * widget.glowAnim.value),
                  blurRadius: 20,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Check Symptoms',
                    style: TextStyle(
                        color: Color(0xFF020810),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2)),
                SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded,
                    color: Color(0xFF020810), size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PulseRings extends StatefulWidget {
  final Animation<double> glowAnim;
  const _PulseRings({required this.glowAnim});

  @override
  State<_PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<_PulseRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _ring1;
  late final Animation<double> _ring2;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat();
    _ring1 = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ring2 = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0.4, 1.0, curve: Curves.easeOut)));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 50, height: 50,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => Stack(alignment: Alignment.center, children: [
          // Ring 1
          Transform.scale(
            scale: 0.5 + _ring1.value * 0.5,
            child: Opacity(
              opacity: (1.0 - _ring1.value) * 0.4,
              child: Container(
                width: 50, height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
          ),
          // Ring 2
          if (_ring2.value > 0)
            Transform.scale(
              scale: 0.5 + _ring2.value * 0.5,
              child: Opacity(
                opacity: (1.0 - _ring2.value) * 0.25,
                child: Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.primary, width: 1.0),
                  ),
                ),
              ),
            ),
          // Center dot
          Container(
            width: 10, height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.5),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  STAT CARD
// ─────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String value, label;
  final IconData icon;
  final Color color;
  final double glow;
  const _StatCard({
    required this.value, required this.label,
    required this.icon, required this.color, required this.glow,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.18)),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.06 * glow),
              blurRadius: 14,
              spreadRadius: 1),
        ],
      ),
      child: Row(children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 14),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: TextStyle(
                        color: color,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
                Text(label,
                    style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w500)),
              ]),
        ),
      ]),
    ),
  );
}

// ─────────────────────────────────────────────────────────────
//  RIPPLE ACTION CARD
// ─────────────────────────────────────────────────────────────
class _RippleActionCard extends StatefulWidget {
  final IconData icon;
  final String title, subtitle;
  final Color color;
  final int delay;
  final VoidCallback onTap;
  const _RippleActionCard({
    required this.icon, required this.title, required this.subtitle,
    required this.color, required this.delay, required this.onTap,
  });

  @override
  State<_RippleActionCard> createState() => _RippleActionCardState();
}

class _RippleActionCardState extends State<_RippleActionCard>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.selectionClick();
        setState(() => _pressed = true);
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: _pressed
                ? widget.color.withOpacity(0.08)
                : AppColors.bgCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.color
                  .withOpacity(_pressed ? 0.4 : 0.18),
              width: _pressed ? 1.2 : 1,
            ),
            boxShadow: _pressed
                ? [
              BoxShadow(
                  color: widget.color.withOpacity(0.15),
                  blurRadius: 16,
                  spreadRadius: 1)
            ]
                : null,
          ),
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: widget.color
                    .withOpacity(_pressed ? 0.2 : 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(widget.icon, color: widget.color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(widget.title,
                        style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w500)),
                    Text(widget.subtitle,
                        style: TextStyle(
                            color: _pressed
                                ? widget.color
                                : AppColors.textWhite,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2)),
                  ]),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: _pressed ? widget.color : AppColors.textMuted,
              size: 11,
            ),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  TIP CARD with shimmer on first load
// ─────────────────────────────────────────────────────────────
class _TipCard extends StatefulWidget {
  final String emoji, title, tip;
  final Color color;
  const _TipCard(
      {required this.emoji,
        required this.title,
        required this.tip,
        required this.color});

  @override
  State<_TipCard> createState() => _TipCardState();
}

class _TipCardState extends State<_TipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat();
  }

  @override
  void dispose() { _shimmerCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmerCtrl,
      builder: (_, __) => Container(
        width: 145,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: widget.color.withOpacity(0.22)),
          boxShadow: [
            BoxShadow(
                color: widget.color.withOpacity(0.05),
                blurRadius: 12,
                spreadRadius: 1),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Emoji in circle
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: widget.color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: widget.color.withOpacity(0.2)),
            ),
            child: Center(
              child: Text(widget.emoji,
                  style: const TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(height: 8),
          Text(widget.title,
              style: TextStyle(
                  color: widget.color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2)),
          const SizedBox(height: 3),
          Text(widget.tip,
              style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  height: 1.4),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  CUSTOM PAINTERS
// ─────────────────────────────────────────────────────────────

// Live scrolling ECG painter for hero card background
class _LiveEcgPainter extends CustomPainter {
  final double t;
  const _LiveEcgPainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withOpacity(0.12)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    final w = size.width;
    final h = size.height;
    final mid = h * 0.5;
    final offset = t * w * 0.5; // scroll offset

    // Draw two repeating ECG waves
    for (int rep = 0; rep < 3; rep++) {
      final ox = rep * w * 0.5 - offset % (w * 0.5);
      if (rep == 0) {
        path.moveTo(ox, mid);
      } else {
        path.lineTo(ox, mid);
      }
      path.lineTo(ox + w * 0.06, mid);
      path.lineTo(ox + w * 0.09, mid - h * 0.2);
      path.lineTo(ox + w * 0.12, mid + h * 0.35);
      path.lineTo(ox + w * 0.155, mid - h * 0.45);
      path.lineTo(ox + w * 0.185, mid + h * 0.45);
      path.lineTo(ox + w * 0.22, mid - h * 0.1);
      path.lineTo(ox + w * 0.28, mid);
      path.lineTo(ox + w * 0.5, mid);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_LiveEcgPainter o) => o.t != t;
}