// ============================================================
// 📁 lib/features/auth/screens/splash_screen.dart
// ─────────────────────────────────────────────────────────────
// Animated splash screen shown on app launch.
// Auto-navigates based on login state.
// ============================================================

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../../../core/constants/app_strings.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _ambientController;
  late final AnimationController _waveController;

  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _footerFade;
  late final Animation<Offset> _footerSlide;
  late final Animation<double> _bgZoom;
  late final Animation<double> _glowPulse;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _navigate();
  }

  void _setupAnimations() {
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _logoFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.58, curve: Curves.easeOutBack),
      ),
    );

    _titleFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.25, 0.70, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.28),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.25, 0.70, curve: Curves.easeOutCubic),
      ),
    );

    _taglineFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.42, 0.85, curve: Curves.easeOut),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.42, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    _footerFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
    );
    _footerSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.55, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _bgZoom = Tween<double>(begin: 1.0, end: 1.07).animate(
      CurvedAnimation(parent: _ambientController, curve: Curves.easeInOut),
    );
    _glowPulse = Tween<double>(begin: 0.35, end: 0.75).animate(
      CurvedAnimation(parent: _ambientController, curve: Curves.easeInOut),
    );

    _introController.forward();
  }

  Future<void> _navigate() async {
    final auth = context.read<AuthProvider>();
    await Future.wait([
      Future.delayed(const Duration(milliseconds: 2600)),
      auth.ensureSessionLoaded(),
    ]);
    if (!mounted) return;

    if (auth.isLoggedIn) {
      Navigator.of(context).pushReplacementNamed('/main');
    } else {
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    _ambientController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Slow Ken Burns background zoom
          AnimatedBuilder(
            animation: _bgZoom,
            builder: (context, child) {
              return Transform.scale(
                scale: _bgZoom.value,
                child: child,
              );
            },
            child: Image.asset(
              'assets/images/aidc_building.jpg',
              fit: BoxFit.cover,
            ),
          ),
          // Deep navy-to-royal-blue gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF091124).withValues(alpha: 0.84),
                  const Color(0xFF17337A).withValues(alpha: 0.86),
                  const Color(0xFF071226).withValues(alpha: 0.95),
                ],
              ),
            ),
          ),
          // Subtle radial ambient glow behind center emblem
          AnimatedBuilder(
            animation: _glowPulse,
            builder: (context, _) {
              return IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.15),
                      radius: 0.85,
                      colors: [
                        const Color(0xFF38BDF8)
                            .withValues(alpha: 0.16 * _glowPulse.value),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),
                // Glassmorphism Logo Card with animated pulse ring
                FadeTransition(
                  opacity: _logoFade,
                  child: ScaleTransition(
                    scale: _logoScale,
                    child: _buildGlassLogoCard(),
                  ),
                ),
                SizedBox(height: 26.h),
                // Staggered Shimmer Title
                SlideTransition(
                  position: _titleSlide,
                  child: FadeTransition(
                    opacity: _titleFade,
                    child: _buildShimmerTitle(),
                  ),
                ),
                SizedBox(height: 8.h),
                // Staggered Tagline
                SlideTransition(
                  position: _taglineSlide,
                  child: FadeTransition(
                    opacity: _taglineFade,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 28.w),
                      child: Text(
                        AppStrings.appTagline,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: 0.78),
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(flex: 3),
                // Continuous Loading Indicator + Glass Powered By Footer
                SlideTransition(
                  position: _footerSlide,
                  child: FadeTransition(
                    opacity: _footerFade,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (i) => _buildWaveDot(i)),
                        ),
                        SizedBox(height: 22.h),
                        _buildPoweredBy(),
                        SizedBox(height: 16.h),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassLogoCard() {
    return AnimatedBuilder(
      animation: _glowPulse,
      builder: (context, child) {
        return Container(
          padding: EdgeInsets.all(6.r),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(34.r),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.36),
                const Color(0xFF60A5FA).withValues(alpha: 0.18),
                Colors.white.withValues(alpha: 0.12),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF38BDF8)
                    .withValues(alpha: 0.24 * _glowPulse.value),
                blurRadius: 28,
                spreadRadius: 2,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 22,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28.r),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                width: 108.r,
                height: 108.r,
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(28.r),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.7),
                    width: 1.2,
                  ),
                ),
                child: child,
              ),
            ),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.r),
        child: Image.asset(
          'assets/images/aidc_logo.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget _buildShimmerTitle() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, child) {
        final slide = (_waveController.value * 2.4) - 0.7;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 0.5, -0.2),
              end: Alignment(slide + 0.5, 0.2),
              colors: const [
                Colors.white,
                Color(0xFFBAE6FD),
                Colors.white,
              ],
              stops: const [0.0, 0.5, 1.0],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: Text(
        AppStrings.appName,
        style: GoogleFonts.poppins(
          fontSize: 40.sp,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 2.2,
        ),
      ),
    );
  }

  Widget _buildWaveDot(int index) {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (_, __) {
        final phase = (_waveController.value * 2 * math.pi) - (index * 0.8);
        final pulse = (math.sin(phase) + 1) / 2;
        return Container(
          width: (6 + pulse * 3).r,
          height: (6 + pulse * 3).r,
          margin: EdgeInsets.symmetric(horizontal: 4.w),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.35 + pulse * 0.65),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }

  Widget _buildPoweredBy() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28.w,
              height: 1.h,
              color: Colors.white.withValues(alpha: 0.28),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              child: Text(
                'POWERED BY',
                style: GoogleFonts.poppins(
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.6,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
            ),
            Container(
              width: 28.w,
              height: 1.h,
              color: Colors.white.withValues(alpha: 0.28),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(16.r),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.55),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/webcom_logo.png',
                height: 30.h,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
