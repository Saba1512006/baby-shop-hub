import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  late final AnimationController _orbitCtrl;
  late final AnimationController _entranceCtrl;
  late final AnimationController _shimmerCtrl;

  late final Animation<double> _floatAnimation;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _loaderFade;

  @override
  void initState() {
    super.initState();

    // 1. Floating Animation (Logo) - Continuous
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(begin: 0, end: 15).animate(
      CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut),
    );

    // 2. Orbit Animation (Stars) - Continuous
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8), // Slow orbit
    )..repeat();

    // 3. Shimmer Animation (Text) - Continuous
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    // 4. Entrance Animations - One time
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    // Logo: Fade In + Scale Up (0.0 - 0.8s)
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
      ),
    );
    _logoScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOutBack),
      ),
    );

    // Text: Fade In + Slide Up (0.3 - 1.1s)
    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOut),
      ),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.5), // Starts slightly below
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOut),
      ),
    );

    // Loader: Fade In (0.6 - 1.1s)
    _loaderFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.6, 0.9, curve: Curves.easeIn),
      ),
    );

    // Start Entrance
    _entranceCtrl.forward();

    // Navigation Timer (Wait for animations + buffer)
    Timer(const Duration(seconds: 4), () {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    });
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _orbitCtrl.dispose();
    _entranceCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF7FAFF), // Very light blue/white
              Color(0xFFEBF4FF), // Slightly deeper light blue
            ],
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo + Stars Area
                  FadeTransition(
                    opacity: _logoFade,
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: SizedBox(
                        width: 240, // Increased container size for orbit
                        height: 240,
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            // Floating Logo
                            AnimatedBuilder(
                              animation: _floatAnimation,
                              builder: (context, child) {
                                return Transform.translate(
                                  offset: Offset(0, -_floatAnimation.value),
                                  child: child,
                                );
                              },
                              child: Image.asset(
                                'assets/images/baby_moon_logo.png',
                                width: 140,
                                height: 140,
                                fit: BoxFit.contain,
                              ),
                            ),

                            // Orbiting Stars
                            AnimatedBuilder(
                              animation: _orbitCtrl,
                              builder: (context, child) {
                                return Transform.rotate(
                                  angle: _orbitCtrl.value * 2 * pi,
                                  child: SizedBox(
                                    width: 220, // Orbit diameter
                                    height: 220,
                                    child: Stack(
                                      children: [
                                        // Star 1
                                        Align(
                                          alignment: Alignment.topCenter,
                                          child: _PulsingStar(
                                            color: const Color(0xFF3A86FF),
                                            delay: 0,
                                          ),
                                        ),
                                        // Star 2
                                        Align(
                                          alignment: const Alignment(0.8, 0.6),
                                          child: _PulsingStar(
                                            color: const Color(0xFF80B0FF),
                                            delay: 0.5,
                                          ),
                                        ),
                                        // Star 3
                                        Align(
                                          alignment: const Alignment(-0.8, 0.6),
                                          child: _PulsingStar(
                                            color: const Color(0xFF4EA7FF),
                                            delay: 1.0,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Static Text with Shimmer
                  FadeTransition(
                    opacity: _textFade,
                    child: SlideTransition(
                      position: _textSlide,
                      child: AnimatedBuilder(
                        animation: _shimmerCtrl,
                        builder: (context, child) {
                          return ShaderMask(
                            shaderCallback: (bounds) {
                              return LinearGradient(
                                colors: const [
                                  Color(0xFF3A86FF),
                                  Color(0xFF80B0FF),
                                  Color(0xFF3A86FF),
                                ],
                                stops: const [0.0, 0.5, 1.0],
                                begin: Alignment(-1.0 + (_shimmerCtrl.value * 2), 0.0),
                                end: Alignment(1.0 + (_shimmerCtrl.value * 2), 0.0),
                                tileMode: TileMode.clamp,
                              ).createShader(bounds);
                            },
                            child: const Text(
                              'BabyShopHub',
                              style: TextStyle(
                                color: Colors.white, // Required for ShaderMask
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Loader
                  FadeTransition(
                    opacity: _loaderFade,
                    child: SizedBox(
                      width: 120,
                      child: LinearProgressIndicator(
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(2),
                        valueColor:
                            const AlwaysStoppedAnimation(Color(0xFF3A86FF)),
                        backgroundColor: const Color(0xFFE0E9F5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulsingStar extends StatefulWidget {
  final Color color;
  final double delay;

  const _PulsingStar({required this.color, this.delay = 0});

  @override
  State<_PulsingStar> createState() => _PulsingStarState();
}

class _PulsingStarState extends State<_PulsingStar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        // Pulse scale: 0.8 -> 1.2
        final scale = 0.8 + (_ctrl.value * 0.4);
        // Pulse opacity/glow
        final opacity = 0.6 + (_ctrl.value * 0.4);

        return Transform.scale(
          scale: scale,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.color.withOpacity(0.4 * _ctrl.value),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(
              Icons.star_rounded,
              color: widget.color.withOpacity(opacity),
              size: 20,
            ),
          ),
        );
      },
    );
  }
}
