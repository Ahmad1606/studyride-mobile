import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/themes/app_theme.dart';
import '../../controllers/common/auth_controller.dart';

/// Splash: brand, loading dots, then Home / First-time setup / Login.
/// Moves on by itself after the login check (at least 2 s);
/// a tap skips the rest of the wait.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with TickerProviderStateMixin {
  final AuthController authController = Get.find<AuthController>();

  /// Shortest time the splash stays on screen (unless tapped).
  static const Duration _minDuration = Duration(seconds: 2);

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  late final AnimationController _dots = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  final Completer<void> _skip = Completer<void>();
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    // Start after the first frame: the check changes auth values.
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _intro.dispose();
    _dots.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    // Check the stored token (with Laravel) while the splash shows.
    final Future<void> check = authController.loadStoredAuthentication();

    // Wait at least 2 s, or until the user taps.
    await Future.any([Future.delayed(_minDuration), _skip.future]);
    await check;

    if (!mounted || _navigated) return;
    _navigated = true;

    // Students -> student home, drivers -> driver home,
    // first sign-in -> setup (homeRoute decides), otherwise Login.
    if (authController.isLoggedIn.value) {
      Get.offNamed(authController.homeRoute);
    } else {
      Get.offNamed(AppRoutes.login);
    }
  }

  void _onTap() {
    if (!_skip.isCompleted) _skip.complete();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _intro, curve: Curves.easeOut);
    final scale = Tween<double>(begin: 0.92, end: 1).animate(fade);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // White status-bar icons, no dark band behind them.
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.darkColor,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onTap,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.darkColor, AppTheme.heroColor],
              ),
            ),
            child: Stack(
              // Fill the screen so the content centres on the full width.
              fit: StackFit.expand,
              children: [
                // Decorative circles
                const Positioned(
                  top: -96,
                  right: -96,
                  child: _Circle(size: 288, opacity: 0.10),
                ),
                const Positioned(
                  bottom: -128,
                  left: -128,
                  child: _Circle(size: 384, opacity: 0.08),
                ),
                Positioned(
                  top: MediaQuery.of(context).size.height / 3,
                  left: -64,
                  child: const _Circle(size: 192, opacity: 0.05),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      const Spacer(),

                      // Brand block
                      FadeTransition(
                        opacity: fade,
                        child: ScaleTransition(
                          scale: scale,
                          child: const _BrandBlock(),
                        ),
                      ),

                      // Bottom: loading dots + university
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              _LoadingDots(animation: _dots),
                              const SizedBox(height: 32),
                              const _UniversityLine(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  final double size;
  final double opacity;

  const _Circle({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _BrandBlock extends StatelessWidget {
  const _BrandBlock();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          // Logo tile
          Container(
            width: 96,
            height: 96,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.25),
                  blurRadius: 40,
                  offset: const Offset(0, 20),
                ),
              ],
            ),
            child: SvgPicture.string(_busSvg, width: 44, height: 44),
          ),
          const SizedBox(height: 24),

          // Wordmark
          Text(
            'StudyRide',
            style: AppTheme.heading(34, color: Colors.white)
                .copyWith(letterSpacing: -0.5),
          ),
          const SizedBox(height: 4),
          Text(
            'CAMPUS TRANSPORTATION',
            textAlign: TextAlign.center,
            style: AppTheme.heading(
              11,
              weight: FontWeight.w400,
              color: AppTheme.primaryColor,
            ).copyWith(letterSpacing: 2.5),
          ),
          const SizedBox(height: 24),

          // Tagline
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Text(
              'Your smart ride companion at UMPSA',
              textAlign: TextAlign.center,
              style: AppTheme.body(
                13.5,
                color: Colors.white.withOpacity(0.55),
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three teal dots pulsing one after another.
class _LoadingDots extends StatelessWidget {
  final Animation<double> animation;

  const _LoadingDots({required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            // Each dot starts 0.15 s (1/8 of the cycle) after the previous one.
            final double t = (animation.value - i * 0.125) % 1.0;
            final double wave = (math.sin(t * 2 * math.pi) + 1) / 2; // 0..1

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Transform.scale(
                scale: 0.8 + 0.3 * wave,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color:
                        AppTheme.primaryColor.withOpacity(0.35 + 0.55 * wave),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _UniversityLine extends StatelessWidget {
  const _UniversityLine();

  @override
  Widget build(BuildContext context) {
    final Widget rule = Container(
      width: 32,
      height: 1,
      color: AppTheme.primaryColor.withOpacity(0.20),
    );

    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            rule,
            const SizedBox(width: 8),
            Text(
              'DEVELOPED FOR',
              style: AppTheme.body(
                9.5,
                color: Colors.white.withOpacity(0.35),
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(width: 8),
            rule,
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Universiti Malaysia Pahang Al-Sultan Abdullah',
          textAlign: TextAlign.center,
          style: AppTheme.heading(
            10.5,
            weight: FontWeight.w500,
            color: Colors.white.withOpacity(0.45),
          ),
        ),
      ],
    );
  }
}

/// Bus mark (white body, teal windows, navy wheels).
const String _busSvg = '''
<svg width="44" height="44" viewBox="0 0 44 44" fill="none" xmlns="http://www.w3.org/2000/svg">
<rect x="6" y="12" width="32" height="20" rx="4" fill="white" fill-opacity="0.95"/>
<rect x="8" y="14" width="10" height="7" rx="2" fill="#08BBD0" fill-opacity="0.8"/>
<rect x="20" y="14" width="16" height="7" rx="2" fill="#08BBD0" fill-opacity="0.8"/>
<rect x="28" y="21" width="6" height="8" rx="1.5" fill="#2C7C96" fill-opacity="0.6"/>
<circle cx="13" cy="33" r="3.5" fill="#17253A"/>
<circle cx="13" cy="33" r="1.5" fill="white" fill-opacity="0.5"/>
<circle cx="31" cy="33" r="3.5" fill="#17253A"/>
<circle cx="31" cy="33" r="1.5" fill="white" fill-opacity="0.5"/>
<rect x="6" y="24" width="32" height="2" rx="1" fill="#08BBD0" fill-opacity="0.3"/>
</svg>
''';
