import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/route_names.dart';
import '../../core/theme/app_colors.dart';

class RoleSelectPage extends ConsumerStatefulWidget {
  const RoleSelectPage({super.key});

  @override
  ConsumerState<RoleSelectPage> createState() => _RoleSelectPageState();
}

class _RoleSelectPageState extends ConsumerState<RoleSelectPage>
    with TickerProviderStateMixin {
  late AnimationController _auroraController;
  late AnimationController _entryController;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();

    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeIn = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
    );

    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
    ));

    _entryController.forward();
  }

  @override
  void dispose() {
    _auroraController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF9F7),
        body: Stack(
          children: [
            // --- Aurora Background ---
            AnimatedBuilder(
              animation: _auroraController,
              builder: (context, _) => CustomPaint(
                size: Size(size.width, size.height),
                painter: _AuroraPainter(_auroraController.value),
              ),
            ),

            // --- Frosted glass wash ---
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFFAF9F7).withOpacity(0.72),
                      const Color(0xFFF5F3EF).withOpacity(0.88),
                    ],
                  ),
                ),
              ),
            ),

            // --- Noise texture overlay removed due to 404 ---
            const SizedBox.shrink(),

            // --- Decorative top arc ---
            Positioned(
              top: -120,
              left: -80,
              child: _buildDecorativeArc(),
            ),

            // --- Content ---
            SafeArea(
              child: FadeTransition(
                opacity: _fadeIn,
                child: SlideTransition(
                  position: _slideUp,
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        const SizedBox(height: 48),

                        // --- Wordmark badge ---
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                  color: const Color(0xFFE2DDD6), width: 1),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 12,
                                  offset: const Offset(0, 2),
                                )
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(0xFF14b8a6),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'STOCKSMART',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 2.2,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 52),

                        // --- Hero heading ---
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Welcome.',
                              style: TextStyle(
                                fontFamily: 'Georgia',
                                fontSize: 54,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                                letterSpacing: -2.0,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ShaderMask(
                              shaderCallback: (bounds) =>
                                  const LinearGradient(
                                colors: [Color(0xFF14b8a6), Color(0xFF8b5cf6)],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ).createShader(bounds),
                              child: const Text(
                                'Choose your path.',
                                style: TextStyle(
                                  fontFamily: 'Georgia',
                                  fontSize: 54,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -2.0,
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        const Text(
                          'One platform — two powerful experiences.\nTell us who you are to get started.',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF94A3B8),
                            height: 1.6,
                            letterSpacing: 0.1,
                          ),
                        ),

                        const SizedBox(height: 52),

                        // --- Role Cards ---
                        _RoleCard(
                          title: 'Shop Owner',
                          label: 'FOR MERCHANTS',
                          subtitle:
                              'Manage inventory, process orders and track your daily sales performance.',
                          icon: Icons.storefront_rounded,
                          accentColor: const Color(0xFF14b8a6),
                          gradientColors: const [
                            Color(0xFF0D9488),
                            Color(0xFF14b8a6),
                            Color(0xFF5EEAD4),
                          ],
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            context.push(RouteNames.login);
                          },
                        ),

                        const SizedBox(height: 16),

                        _RoleCard(
                          title: 'Shopper',
                          label: 'FOR CUSTOMERS',
                          subtitle:
                              'Discover nearby stores, browse products and place your orders with ease.',
                          icon: Icons.shopping_bag_rounded,
                          accentColor: const Color(0xFF8b5cf6),
                          gradientColors: const [
                            Color(0xFF6D28D9),
                            Color(0xFF8b5cf6),
                            Color(0xFFC4B5FD),
                          ],
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            context.push(RouteNames.shopperLogin);
                          },
                        ),

                        const SizedBox(height: 48),

                        // --- Footer note ---
                        Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Center(
                            child: Text(
                              'You can switch roles at any time from settings',
                              style: TextStyle(
                                fontSize: 12,
                                color: const Color(0xFF94A3B8).withOpacity(0.8),
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDecorativeArc() {
    return SizedBox(
      width: 340,
      height: 340,
      child: CustomPaint(
        painter: _ArcPainter(),
      ),
    );
  }
}

// ─── Role Card ────────────────────────────────────────────────────────────────

class _RoleCard extends StatefulWidget {
  final String title;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  State<_RoleCard> createState() => _RoleCardState();
}

class _RoleCardState extends State<_RoleCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _elevation;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.975).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    _elevation = Tween<double>(begin: 1.0, end: 0.4).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        _ctrl.forward();
        setState(() => _pressed = true);
      },
      onTapUp: (_) {
        _ctrl.reverse();
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () {
        _ctrl.reverse();
        setState(() => _pressed = false);
      },
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) => Transform.scale(
          scale: _scale.value,
          child: child,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: widget.accentColor.withOpacity(0.18 * _elevation.value),
                blurRadius: 32,
                spreadRadius: 0,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.06 * _elevation.value),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.9),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // --- Icon block with gradient ---
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: widget.gradientColors,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: widget.accentColor.withOpacity(0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          )
                        ],
                      ),
                      child: Icon(
                        widget.icon,
                        size: 28,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(width: 18),

                    // --- Text ---
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.8,
                              color: widget.accentColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.6,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.subtitle,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF94A3B8),
                              height: 1.45,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 12),

                    // --- Arrow button ---
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            widget.accentColor.withOpacity(0.12),
                            widget.accentColor.withOpacity(0.06),
                          ],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.accentColor.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: widget.accentColor,
                        size: 17,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Aurora Painter ───────────────────────────────────────────────────────────

class _AuroraPainter extends CustomPainter {
  final double time;
  _AuroraPainter(this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final t = time * 2 * math.pi;

    void _drawBlob(Offset center, double radius, Color color) {
      final paint = Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.6);
      canvas.drawCircle(center, radius, paint);
    }

    // Teal blobs
    _drawBlob(
      Offset(
        size.width * 0.15 + math.cos(t * 0.7) * 90,
        size.height * 0.18 + math.sin(t * 0.9) * 70,
      ),
      210,
      const Color(0xFF14b8a6).withOpacity(0.28),
    );
    _drawBlob(
      Offset(
        size.width * 0.6 + math.cos(t * 0.4 + 1.2) * 60,
        size.height * 0.85 + math.sin(t * 0.5) * 50,
      ),
      160,
      const Color(0xFF14b8a6).withOpacity(0.18),
    );

    // Purple blobs
    _drawBlob(
      Offset(
        size.width * 0.85 + math.sin(t * 0.6) * 80,
        size.height * 0.65 + math.cos(t * 0.8) * 90,
      ),
      230,
      const Color(0xFF8b5cf6).withOpacity(0.25),
    );

    // Warm amber accent
    _drawBlob(
      Offset(
        size.width * 0.5 + math.cos(t * 0.3 + math.pi) * 110,
        size.height * 0.42 + math.sin(t * 0.4 + math.pi) * 80,
      ),
      180,
      const Color(0xFFF59E0B).withOpacity(0.10),
    );

    // Blue-sky subtle wash
    _drawBlob(
      Offset(
        size.width * 0.9 + math.cos(t * 0.5) * 60,
        size.height * 0.08 + math.sin(t * 0.7) * 40,
      ),
      140,
      const Color(0xFF38BDF8).withOpacity(0.14),
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) => old.time != time;
}

// ─── Decorative Arc Painter ───────────────────────────────────────────────────

class _ArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const Color(0xFF14b8a6).withOpacity(0.12);

    for (int i = 0; i < 4; i++) {
      final r = 80.0 + i * 44;
      canvas.drawCircle(Offset(size.width * 0.3, size.height * 0.3), r, paint);
    }

    // Dashed-dot accent
    final dotPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = const Color(0xFF8b5cf6).withOpacity(0.18);

    for (int i = 0; i < 8; i++) {
      final angle = (i / 8) * 2 * math.pi;
      final r = 155.0;
      canvas.drawCircle(
        Offset(
          size.width * 0.3 + math.cos(angle) * r,
          size.height * 0.3 + math.sin(angle) * r,
        ),
        3,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArcPainter _) => false;
}