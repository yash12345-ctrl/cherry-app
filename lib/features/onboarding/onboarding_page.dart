import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/route_names.dart';
import '../../core/theme/app_colors.dart';

// ─── Data ─────────────────────────────────────────────────────────────────────

class OnboardingSlide {
  final String eyebrow;
  final String title;
  final String highlight; // gradient word
  final String description;
  final IconData icon;
  final List<Color> palette;
  final String tag;

  const OnboardingSlide({
    required this.eyebrow,
    required this.title,
    required this.highlight,
    required this.description,
    required this.icon,
    required this.palette,
    required this.tag,
  });
}

const _slides = [
  OnboardingSlide(
    eyebrow: '01 — DISCOVER',
    title: 'Find What\'s',
    highlight: 'Nearby.',
    description:
        'Discover local stores in your neighbourhood and check real-time product inventory at a glance.',
    icon: Icons.storefront_rounded,
    palette: [Color(0xFF14b8a6), Color(0xFF0D9488), Color(0xFF5EEAD4)],
    tag: 'LOCAL STORES',
  ),
  OnboardingSlide(
    eyebrow: '02 — ORDER',
    title: 'Effortless',
    highlight: 'Ordering.',
    description:
        'Browse products, add them to your cart and place orders seamlessly — no queues, no hassle.',
    icon: Icons.shopping_bag_rounded,
    palette: [Color(0xFF8b5cf6), Color(0xFF6D28D9), Color(0xFFC4B5FD)],
    tag: 'FAST CHECKOUT',
  ),
  OnboardingSlide(
    eyebrow: '03 — MANAGE',
    title: 'Grow Your',
    highlight: 'Shop.',
    description:
        'Track your stock, manage incoming orders and scale your local business — all from one place.',
    icon: Icons.inventory_2_rounded,
    palette: [Color(0xFFF59E0B), Color(0xFFD97706), Color(0xFFFDE68A)],
    tag: 'FOR OWNERS',
  ),
];

// ─── Page ─────────────────────────────────────────────────────────────────────

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Per-slide entry animation
  late AnimationController _slideAnim;
  late Animation<double> _contentFade;
  late Animation<Offset> _contentSlide;

  // Aurora background
  late AnimationController _auroraCtrl;

  // Button press
  late AnimationController _btnCtrl;
  late Animation<double> _btnScale;

  @override
  void initState() {
    super.initState();

    _auroraCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 22))
          ..repeat();

    _slideAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _contentFade =
        CurvedAnimation(parent: _slideAnim, curve: const Interval(0.1, 0.8));
    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _slideAnim, curve: Curves.easeOutCubic));

    _btnCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 160));
    _btnScale = Tween<double>(begin: 1.0, end: 0.96)
        .animate(CurvedAnimation(parent: _btnCtrl, curve: Curves.easeInOut));

    _slideAnim.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _slideAnim.dispose();
    _auroraCtrl.dispose();
    _btnCtrl.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    HapticFeedback.selectionClick();
    _slideAnim.forward(from: 0);
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
      );
    } else {
      HapticFeedback.mediumImpact();
      context.go(RouteNames.roleSelect);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_currentPage];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF9F7),
        body: Stack(
          children: [
            // Aurora
            AnimatedBuilder(
              animation: _auroraCtrl,
              builder: (_, __) => CustomPaint(
                size: MediaQuery.of(context).size,
                painter: _OnboardingAuroraPainter(
                  _auroraCtrl.value,
                  slide.palette,
                ),
              ),
            ),

            // Frosted wash
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFFAF9F7).withOpacity(0.74),
                      const Color(0xFFF5F3EF).withOpacity(0.90),
                    ],
                  ),
                ),
              ),
            ),

            // Decorative geometric top-right
            Positioned(
              top: -60,
              right: -60,
              child: _GeometricDeco(palette: slide.palette),
            ),

            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Top bar ──────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Logo badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                                color: const Color(0xFFE2DDD6), width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              )
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 400),
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: slide.palette.first,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'STOCKSMART',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2.2,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Skip button
                        AnimatedOpacity(
                          opacity: _currentPage < _slides.length - 1 ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 300),
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              context.go(RouteNames.roleSelect);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.6),
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                    color: const Color(0xFFE2DDD6), width: 1),
                              ),
                              child: const Text(
                                'Skip',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF94A3B8),
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── PageView ─────────────────────────────────────────────
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      physics: const BouncingScrollPhysics(),
                      onPageChanged: _onPageChanged,
                      itemCount: _slides.length,
                      itemBuilder: (_, index) =>
                          _SlideContent(slide: _slides[index]),
                    ),
                  ),

                  // ── Bottom controls ──────────────────────────────────────
                  FadeTransition(
                    opacity: _contentFade,
                    child: SlideTransition(
                      position: _contentSlide,
                      child: _BottomControls(
                        currentPage: _currentPage,
                        totalPages: _slides.length,
                        slide: slide,
                        btnCtrl: _btnCtrl,
                        btnScale: _btnScale,
                        onNext: _nextPage,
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

// ─── Slide Content ────────────────────────────────────────────────────────────

class _SlideContent extends StatefulWidget {
  final OnboardingSlide slide;
  const _SlideContent({required this.slide});

  @override
  State<_SlideContent> createState() => _SlideContentState();
}

class _SlideContentState extends State<_SlideContent>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _offset;
  late Animation<double> _iconScale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));

    _fade = CurvedAnimation(
        parent: _ctrl, curve: const Interval(0.1, 0.8, curve: Curves.easeOut));
    _offset = Tween<Offset>(
      begin: const Offset(0, 0.07),
      end: Offset.zero,
    ).animate(CurvedAnimation(
        parent: _ctrl, curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic)));
    _iconScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: const Interval(0.0, 0.65, curve: Curves.elasticOut)),
    );

    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.slide;

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _offset,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),

              // ── Icon card ──────────────────────────────────────────────
              ScaleTransition(
                scale: _iconScale,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _IconCard(slide: s),
                ),
              ),

              const SizedBox(height: 40),

              // ── Eyebrow ────────────────────────────────────────────────
              Text(
                s.eyebrow,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.0,
                  color: s.palette.first,
                ),
              ),

              const SizedBox(height: 10),

              // ── Title ──────────────────────────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.title,
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 46,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                      letterSpacing: -1.8,
                      height: 1.0,
                    ),
                  ),
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: s.palette,
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ).createShader(bounds),
                    child: Text(
                      s.highlight,
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 46,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -1.8,
                        height: 1.05,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── Description ────────────────────────────────────────────
              Text(
                s.description,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF94A3B8),
                  height: 1.65,
                  letterSpacing: 0.1,
                ),
              ),

              const SizedBox(height: 28),

              // ── Feature tag chip ───────────────────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: s.palette.first.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: s.palette.first.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: s.palette.first,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      s.tag,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.8,
                        color: s.palette.first,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Icon Card ────────────────────────────────────────────────────────────────

class _IconCard extends StatelessWidget {
  final OnboardingSlide slide;
  const _IconCard({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: slide.palette,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: slide.palette.first.withOpacity(0.35),
            blurRadius: 28,
            spreadRadius: 0,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: slide.palette.first.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Subtle inner highlight
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.12),
              ),
            ),
          ),
          Center(
            child: Icon(
              slide.icon,
              size: 46,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Bottom Controls ──────────────────────────────────────────────────────────

class _BottomControls extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final OnboardingSlide slide;
  final AnimationController btnCtrl;
  final Animation<double> btnScale;
  final VoidCallback onNext;

  const _BottomControls({
    required this.currentPage,
    required this.totalPages,
    required this.slide,
    required this.btnCtrl,
    required this.btnScale,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final isLast = currentPage == totalPages - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Progress indicators ──────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Segmented pill bar
              Row(
                children: List.generate(totalPages, (i) {
                  final active = i == currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.only(right: 6),
                    height: 4,
                    width: active ? 28 : 8,
                    decoration: BoxDecoration(
                      gradient: active
                          ? LinearGradient(colors: slide.palette)
                          : null,
                      color: active ? null : const Color(0xFFE2DDD6),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              // Page counter
              Text(
                '${currentPage + 1} / $totalPages',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFCBD5E1),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          // ── CTA Button ────────────────────────────────────────────────
          GestureDetector(
            onTapDown: (_) => btnCtrl.forward(),
            onTapUp: (_) {
              btnCtrl.reverse();
              onNext();
            },
            onTapCancel: () => btnCtrl.reverse(),
            child: ScaleTransition(
              scale: btnScale,
              child: Container(
                height: 58,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: slide.palette,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: slide.palette.first.withOpacity(0.32),
                      blurRadius: 20,
                      spreadRadius: 0,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Inner shimmer highlight
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 28,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(18)),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withOpacity(0.14),
                              Colors.white.withOpacity(0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isLast ? 'Get Started' : 'Continue',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Aurora Painter ───────────────────────────────────────────────────────────

class _OnboardingAuroraPainter extends CustomPainter {
  final double time;
  final List<Color> palette;

  _OnboardingAuroraPainter(this.time, this.palette);

  @override
  void paint(Canvas canvas, Size size) {
    final t = time * 2 * math.pi;

    void blob(Offset center, double radius, Color color, double opacity) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = color.withOpacity(opacity)
          ..maskFilter =
              MaskFilter.blur(BlurStyle.normal, radius * 0.55),
      );
    }

    // Primary palette blobs
    blob(
      Offset(
        size.width * 0.15 + math.cos(t * 0.6) * 90,
        size.height * 0.25 + math.sin(t * 0.8) * 70,
      ),
      200,
      palette.first,
      0.26,
    );

    blob(
      Offset(
        size.width * 0.82 + math.sin(t * 0.5) * 80,
        size.height * 0.7 + math.cos(t * 0.7) * 80,
      ),
      190,
      palette.length > 1 ? palette[1] : palette.first,
      0.20,
    );

    // Static ambient warm blob
    blob(
      Offset(
        size.width * 0.5 + math.cos(t * 0.3 + math.pi) * 100,
        size.height * 0.5 + math.sin(t * 0.4 + math.pi) * 60,
      ),
      160,
      const Color(0xFFF59E0B),
      0.07,
    );
  }

  @override
  bool shouldRepaint(covariant _OnboardingAuroraPainter old) =>
      old.time != time || old.palette != palette;
}

// ─── Geometric Decoration ─────────────────────────────────────────────────────

class _GeometricDeco extends StatelessWidget {
  final List<Color> palette;
  const _GeometricDeco({required this.palette});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 200,
      child: CustomPaint(
        painter: _GeometricPainter(palette),
      ),
    );
  }
}

class _GeometricPainter extends CustomPainter {
  final List<Color> palette;
  _GeometricPainter(this.palette);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.6;
    final cy = size.height * 0.4;

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = palette.first.withOpacity(0.12);

    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(Offset(cx, cy), 50.0 + i * 36, strokePaint);
    }

    final dotPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = palette.first.withOpacity(0.20);

    for (int i = 0; i < 6; i++) {
      final angle = (i / 6) * 2 * math.pi;
      canvas.drawCircle(
        Offset(cx + math.cos(angle) * 118, cy + math.sin(angle) * 118),
        2.5,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GeometricPainter old) =>
      old.palette != palette;
}