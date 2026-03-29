import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/theme.dart';
import '../utils/logo_asset.dart';
import 'auth/login_screen.dart';
import 'home/home_screen.dart';


class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  late final AnimationController _ambientCtrl;
  late final AnimationController _orbitCtrl;
  late final AnimationController _scanCtrl;
  late final AnimationController _particleCtrl;
  late final AnimationController _logoCtrl;
  late final AnimationController _ecgCtrl;
  late final AnimationController _textCtrl;
  late final AnimationController _loaderCtrl;
  late final AnimationController _exitCtrl;

  late final Animation<double> _logoPop;
  late final Animation<double> _logoGlow;
  late final Animation<double> _ringBurst;
  late final Animation<double> _ringFade;
  late final Animation<double> _ecgDraw;
  late final Animation<double> _ecgFade;
  late final Animation<double> _titleY;
  late final Animation<double> _titleAlpha;
  late final Animation<double> _badgeY;
  late final Animation<double> _badgeAlpha;
  late final Animation<double> _taglineAlpha;
  late final Animation<double> _loaderFill;
  late final Animation<double> _loaderAlpha;
  late final Animation<double> _exitWarp;
  late final Animation<double> _exitFade;

  late final List<_ParticleDot> _particles;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
    _buildParticles();
    _buildControllers();
    _buildAnimations();
    _startAmbient();
    _runSequence();
  }

  void _buildParticles() {
    final rng = Random(7);
    _particles = List.generate(22, (i) => _ParticleDot(
      x:       rng.nextDouble(),
      y:       rng.nextDouble(),
      r:       1.5 + rng.nextDouble() * 3.5,
      speed:   0.25 + rng.nextDouble() * 0.6,
      phase:   rng.nextDouble() * 2 * pi,
      alpha:   0.1 + rng.nextDouble() * 0.35,
      isPlus:  i % 5 == 0,
    ));
  }

  void _buildControllers() {
    _ambientCtrl  = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat(reverse: true);
    _orbitCtrl    = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
    _scanCtrl     = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
    _particleCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
    _logoCtrl   = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _ecgCtrl    = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _textCtrl   = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _loaderCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
    _exitCtrl   = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  }

  void _buildAnimations() {
    _logoPop = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.0, 0.65, curve: Curves.elasticOut)));
    _logoGlow = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.0, 0.5)));
    _ringBurst = Tween<double>(begin: 0.85, end: 2.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.2, 1.0, curve: Curves.easeOut)));
    _ringFade = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.3, 1.0)));
    _ecgDraw = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _ecgCtrl, curve: Curves.easeInOut));
    _ecgFade = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _ecgCtrl, curve: const Interval(0.0, 0.3)));
    _titleY = Tween<double>(begin: 50.0, end: 0.0).animate(
        CurvedAnimation(parent: _textCtrl, curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic)));
    _titleAlpha = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _textCtrl, curve: const Interval(0.0, 0.5)));
    _badgeY = Tween<double>(begin: 30.0, end: 0.0).animate(
        CurvedAnimation(parent: _textCtrl, curve: const Interval(0.2, 0.75, curve: Curves.easeOutCubic)));
    _badgeAlpha = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _textCtrl, curve: const Interval(0.2, 0.65)));
    _taglineAlpha = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _textCtrl, curve: const Interval(0.5, 1.0)));
    _loaderAlpha = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _loaderCtrl, curve: const Interval(0.0, 0.25)));
    _loaderFill = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _loaderCtrl, curve: const Interval(0.1, 1.0, curve: Curves.easeInOut)));
    _exitWarp = Tween<double>(begin: 1.0, end: 0.92).animate(
        CurvedAnimation(parent: _exitCtrl, curve: Curves.easeIn));
    _exitFade = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _exitCtrl, curve: Curves.easeIn));
  }

  void _startAmbient() {
    _ambientCtrl.forward();
    _orbitCtrl.forward();
    _scanCtrl.forward();
    _particleCtrl.forward();
  }

  Future<void> _runSequence() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    _ecgCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 500));
    _textCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    _loaderCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 2000));
    await _exitCtrl.forward();
    if (mounted) _navigate();
  }

  void _navigate() {
    final user = FirebaseAuth.instance.currentUser;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, __, ___) =>
      user != null ? const HomeScreen() : const LoginScreen(),
      transitionDuration: const Duration(milliseconds: 600),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      ),
    ));
  }

  @override
  void dispose() {
    _ambientCtrl.dispose(); _orbitCtrl.dispose();
    _scanCtrl.dispose();    _particleCtrl.dispose();
    _logoCtrl.dispose();    _ecgCtrl.dispose();
    _textCtrl.dispose();    _loaderCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: const Color(0xFF020810),
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _ambientCtrl, _orbitCtrl, _scanCtrl, _particleCtrl,
          _logoCtrl, _ecgCtrl, _textCtrl, _loaderCtrl, _exitCtrl,
        ]),
        builder: (_, __) => FadeTransition(
          opacity: _exitFade,
          child: ScaleTransition(
            scale: _exitWarp,
            child: Stack(children: [

              Positioned.fill(child: CustomPaint(
                painter: _DeepSpacePainter(
                  pulse: _ambientCtrl.value,
                  loaderProgress: _loaderFill.value,
                ),
              )),

              Positioned.fill(child: Opacity(
                opacity: 0.025,
                child: CustomPaint(painter: _GridPainter()),
              )),

              Positioned.fill(child: CustomPaint(
                painter: _ParticlePainter(
                  particles: _particles,
                  t: _particleCtrl.value,
                  alpha: _logoGlow.value,
                ),
              )),

              Positioned(
                top: size.height * 0.18,
                left: size.width * 0.5 - 70,
                child: SizedBox(
                  width: 140, height: 140,
                  child: CustomPaint(
                    painter: _DnaOrbitPainter(
                      t: _orbitCtrl.value,
                      alpha: _logoGlow.value,
                    ),
                  ),
                ),
              ),

              Positioned(
                top: size.height * 0.18,
                left: size.width * 0.5 - 70,
                child: SizedBox(
                  width: 140, height: 140,
                  child: ClipRect(child: CustomPaint(
                    painter: _ScanLinePainter(t: _scanCtrl.value),
                  )),
                ),
              ),

              Center(child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  SizedBox(
                    width: 180, height: 180,
                    child: Stack(alignment: Alignment.center, children: [

                      if (_ringFade.value > 0.01)
                        Transform.scale(
                          scale: _ringBurst.value,
                          child: Opacity(
                            opacity: _ringFade.value * 0.7,
                            child: Container(
                              width: 120, height: 120,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.primary, width: 1.5),
                              ),
                            ),
                          ),
                        ),

                      if (_ringFade.value > 0.01)
                        Transform.scale(
                          scale: _ringBurst.value * 0.75,
                          child: Opacity(
                            opacity: _ringFade.value * 0.4,
                            child: Container(
                              width: 120, height: 120,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primary.withOpacity(0.5),
                                  width: 1,
                                ),
                              ),
                            ),
                          ),
                        ),

                      Container(
                        width: 130, height: 130,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [
                            AppColors.primary.withOpacity(0.18 * _logoGlow.value *
                                (0.8 + 0.2 * _ambientCtrl.value)),
                            Colors.transparent,
                          ]),
                        ),
                      ),

                      // ── LOGO with pop animation ──
                      Transform.scale(
                        scale: _logoPop.value,
                        child: Container(
                          width: 130, height: 130,
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(
                                    0.55 * _logoGlow.value),
                                blurRadius: 45,
                                spreadRadius: 5,
                              ),
                              BoxShadow(
                                color: AppColors.primary.withOpacity(
                                    0.2 * _logoGlow.value),
                                blurRadius: 90,
                                spreadRadius: 15,
                              ),
                            ],
                          ),
                          child: Image.memory(
                            kLogoBytes,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ]),
                  ),

                  Opacity(
                    opacity: _ecgFade.value,
                    child: SizedBox(
                      width: size.width * 0.72,
                      height: 40,
                      child: CustomPaint(
                        painter: _EcgPainter(
                          progress: _ecgDraw.value,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  Transform.translate(
                    offset: Offset(0, _titleY.value),
                    child: Opacity(
                      opacity: _titleAlpha.value,
                      child: ShaderMask(
                        shaderCallback: (bounds) {
                          final shimmerX = _loaderFill.value * 2 - 0.5;
                          return LinearGradient(
                            colors: const [
                              Color(0xFFDDFFF9),
                              Color(0xFFFFFFFF),
                              Color(0xFF00E5C3),
                              Color(0xFFFFFFFF),
                              Color(0xFFDDFFF9),
                            ],
                            stops: [
                              (shimmerX - 0.4).clamp(0.0, 1.0),
                              (shimmerX - 0.1).clamp(0.0, 1.0),
                              shimmerX.clamp(0.0, 1.0),
                              (shimmerX + 0.1).clamp(0.0, 1.0),
                              (shimmerX + 0.4).clamp(0.0, 1.0),
                            ],
                          ).createShader(bounds);
                        },
                        child: const Text(
                          'CureHealth',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -2.0,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Transform.translate(
                    offset: Offset(0, _badgeY.value),
                    child: Opacity(
                      opacity: _badgeAlpha.value,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.08),
                              blurRadius: 20, spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          _AnimatedPulseDot(ctrl: _ambientCtrl),
                          const SizedBox(width: 7),
                          const Text(
                            'AI POWERED  ·  CureHealth',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Opacity(
                    opacity: _taglineAlpha.value,
                    child: const Text(
                      'Diagnose smarter. Live healthier.',
                      style: TextStyle(
                        color: Color(0xFF4A6670),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),

                  const SizedBox(height: 72),

                  Opacity(
                    opacity: _loaderAlpha.value,
                    child: Column(children: [
                      _SegmentedLoader(progress: _loaderFill.value, width: 200),
                      const SizedBox(height: 14),
                      Text(
                        _loadingLabel(_loaderFill.value),
                        style: const TextStyle(
                          color: Color(0xFF2A4A50),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ]),
                  ),
                ],
              )),

              Positioned(
                bottom: 28, left: 0, right: 0,
                child: Opacity(
                  opacity: _taglineAlpha.value * 0.4,
                  child: const Center(
                    child: Text('v2.0  ·  CureHealth AI',
                        style: TextStyle(
                          color: Color(0xFF1A3040),
                          fontSize: 10,
                          letterSpacing: 2,
                        )),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  String _loadingLabel(double p) {
    if (p < 0.25) return 'STARTING UP';
    if (p < 0.5)  return 'LOADING AI ENGINE';
    if (p < 0.75) return 'SYNCING DATA';
    if (p < 0.95) return 'ALMOST READY';
    return 'WELCOME';
  }
}

class _AnimatedPulseDot extends StatelessWidget {
  final AnimationController ctrl;
  const _AnimatedPulseDot({required this.ctrl});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, __) => Container(
        width: 7, height: 7,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.6 + 0.4 * ctrl.value),
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(
            color: AppColors.primary.withOpacity(0.4 * ctrl.value),
            blurRadius: 6, spreadRadius: 1,
          )],
        ),
      ),
    );
  }
}

class _SegmentedLoader extends StatelessWidget {
  final double progress;
  final double width;
  const _SegmentedLoader({required this.progress, required this.width});
  @override
  Widget build(BuildContext context) {
    const segments = 12;
    final filled  = (progress * segments).floor();
    final partial = (progress * segments) - filled;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(segments, (i) {
        double fill;
        if (i < filled) fill = 1.0;
        else if (i == filled) fill = partial;
        else fill = 0.0;
        return Container(
          width: (width - (segments - 1) * 3) / segments,
          height: 4,
          margin: const EdgeInsets.only(right: 3),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(2),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: fill,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  AppColors.primary,
                  AppColors.primary.withOpacity(0.7),
                ]),
                borderRadius: BorderRadius.circular(2),
                boxShadow: fill > 0 ? [BoxShadow(
                  color: AppColors.primary.withOpacity(0.5),
                  blurRadius: 4,
                )] : null,
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _DeepSpacePainter extends CustomPainter {
  final double pulse;
  final double loaderProgress;
  const _DeepSpacePainter({required this.pulse, required this.loaderProgress});
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF020810));
    _drawGlow(canvas, size, Offset(size.width * 0.5, size.height * 0.28),
        size.width * 0.85, AppColors.primary.withOpacity(0.11 + 0.03 * pulse));
    _drawGlow(canvas, size, Offset(size.width * 0.5, size.height * 0.9),
        size.width * 0.6, AppColors.primary.withOpacity(0.06 * loaderProgress));
    _drawGlow(canvas, size, Offset(-20, -20),
        size.width * 0.5, const Color(0xFF004D44).withOpacity(0.18));
    _drawGlow(canvas, size, Offset(size.width + 20, size.height + 20),
        size.width * 0.4, const Color(0xFF001A22).withOpacity(0.25));
  }
  void _drawGlow(Canvas canvas, Size size, Offset center, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }
  @override
  bool shouldRepaint(_DeepSpacePainter o) =>
      o.pulse != pulse || o.loaderProgress != loaderProgress;
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.primary..strokeWidth = 0.5;
    const step = 44.0;
    for (double x = 0; x < size.width; x += step)
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    for (double y = 0; y < size.height; y += step)
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
  }
  @override
  bool shouldRepaint(_) => false;
}

class _ParticleDot {
  final double x, y, r, speed, phase, alpha;
  final bool isPlus;
  const _ParticleDot({
    required this.x, required this.y, required this.r,
    required this.speed, required this.phase, required this.alpha,
    required this.isPlus,
  });
}

class _ParticlePainter extends CustomPainter {
  final List<_ParticleDot> particles;
  final double t;
  final double alpha;
  const _ParticlePainter({required this.particles, required this.t, required this.alpha});
  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final angle = t * 2 * pi * p.speed + p.phase;
      final dx = sin(angle) * 20;
      final dy = cos(angle * 0.6) * 14;
      final cx = p.x * size.width + dx;
      final cy = p.y * size.height + dy;
      final fade = 0.5 + 0.5 * sin(angle);
      final op = p.alpha * alpha * fade;
      if (p.isPlus) {
        final paint = Paint()
          ..color = AppColors.primary.withOpacity(op * 0.6)
          ..strokeWidth = 1.0..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(cx - p.r, cy), Offset(cx + p.r, cy), paint);
        canvas.drawLine(Offset(cx, cy - p.r), Offset(cx, cy + p.r), paint);
      } else {
        canvas.drawCircle(Offset(cx, cy), p.r * 0.5,
            Paint()..color = AppColors.primary.withOpacity(op));
        canvas.drawCircle(Offset(cx, cy), p.r,
            Paint()
              ..color = AppColors.primary.withOpacity(op * 0.15)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      }
    }
  }
  @override
  bool shouldRepaint(_ParticlePainter o) => o.t != t || o.alpha != alpha;
}

class _DnaOrbitPainter extends CustomPainter {
  final double t;
  final double alpha;
  const _DnaOrbitPainter({required this.t, required this.alpha});
  @override
  void paint(Canvas canvas, Size size) {
    if (alpha < 0.05) return;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rOuter = size.width * 0.44;
    final rInner = size.width * 0.36;
    _drawDashedCircle(canvas, Offset(cx, cy), rOuter,
        AppColors.primary.withOpacity(0.12 * alpha), 28);
    _drawDashedCircle(canvas, Offset(cx, cy), rInner,
        AppColors.primary.withOpacity(0.07 * alpha), 20);
    for (int i = 0; i < 6; i++) {
      final angle = (t * 2 * pi) + (i * 2 * pi / 6);
      final wobble = sin(t * 2 * pi * 2 + i) * 0.06;
      final r = rOuter * (1.0 + wobble);
      final x = cx + cos(angle) * r;
      final y = cy + sin(angle) * r;
      final nodeAlpha = 0.4 + 0.4 * sin(angle + t * pi);
      canvas.drawCircle(Offset(x, y), 7,
          Paint()
            ..color = AppColors.primary.withOpacity(0.15 * alpha * nodeAlpha)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawCircle(Offset(x, y), 3,
          Paint()..color = AppColors.primary.withOpacity(0.7 * alpha * nodeAlpha));
      canvas.drawLine(Offset(cx, cy), Offset(x, y),
          Paint()..color = AppColors.primary.withOpacity(0.05 * alpha)..strokeWidth = 0.5);
    }
  }
  void _drawDashedCircle(Canvas canvas, Offset center, double radius, Color color, int dashes) {
    final paint = Paint()..color = color..strokeWidth = 1.0..style = PaintingStyle.stroke;
    final dashAngle = 2 * pi / (dashes * 2);
    for (int i = 0; i < dashes; i++) {
      final start = i * dashAngle * 2;
      final path = Path()..addArc(Rect.fromCircle(center: center, radius: radius), start, dashAngle);
      canvas.drawPath(path, paint);
    }
  }
  @override
  bool shouldRepaint(_DnaOrbitPainter o) => o.t != t || o.alpha != alpha;
}

class _ScanLinePainter extends CustomPainter {
  final double t;
  const _ScanLinePainter({required this.t});
  @override
  void paint(Canvas canvas, Size size) {
    final progress = (t * 2 * pi);
    final y = size.height * 0.5 + sin(progress) * size.height * 0.5;
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          AppColors.primary.withOpacity(0.15),
          AppColors.primary.withOpacity(0.35),
          AppColors.primary.withOpacity(0.15),
          Colors.transparent,
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
      ).createShader(Rect.fromLTWH(0, y - 20, size.width, 40));
    canvas.drawRect(Rect.fromLTWH(0, y - 20, size.width, 40), paint);
  }
  @override
  bool shouldRepaint(_ScanLinePainter o) => o.t != t;
}

class _EcgPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _EcgPainter({required this.progress, required this.color});

  static const _wavepoints = [
    [0.00, 0.50], [0.08, 0.50], [0.13, 0.35], [0.18, 0.65],
    [0.23, 0.08], [0.28, 0.92], [0.33, 0.35], [0.38, 0.50],
    [0.50, 0.50], [0.55, 0.35], [0.60, 0.65], [0.65, 0.08],
    [0.70, 0.92], [0.75, 0.35], [0.80, 0.50], [1.00, 0.50],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress < 0.01) return;
    final pts = _wavepoints.map((p) => Offset(p[0] * size.width, p[1] * size.height)).toList();
    final totalLen = _len(pts);
    final drawLen  = totalLen * progress;
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    double acc = 0;
    Offset? tip;
    for (int i = 1; i < pts.length; i++) {
      final seg = (pts[i] - pts[i - 1]).distance;
      if (acc + seg >= drawLen) {
        final frac = (drawLen - acc) / seg;
        tip = Offset.lerp(pts[i - 1], pts[i], frac)!;
        path.lineTo(tip.dx, tip.dy);
        break;
      }
      path.lineTo(pts[i].dx, pts[i].dy);
      acc += seg;
    }
    canvas.drawPath(path, Paint()
      ..color = color.withOpacity(0.2)..strokeWidth = 8
      ..style = PaintingStyle.stroke..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawPath(path, Paint()
      ..color = color.withOpacity(0.85)..strokeWidth = 1.8
      ..style = PaintingStyle.stroke..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);
    if (tip != null && progress < 0.98) {
      canvas.drawCircle(tip, 6, Paint()
        ..color = color.withOpacity(0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawCircle(tip, 3, Paint()..color = color);
    }
  }

  double _len(List<Offset> pts) {
    double l = 0;
    for (int i = 1; i < pts.length; i++) l += (pts[i] - pts[i-1]).distance;
    return l;
  }

  @override
  bool shouldRepaint(_EcgPainter o) => o.progress != progress;
}