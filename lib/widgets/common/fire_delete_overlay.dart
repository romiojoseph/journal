import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../theme/app_colors.dart';

class FireDeleteOverlay extends StatefulWidget {
  final VoidCallback onComplete;

  const FireDeleteOverlay({super.key, required this.onComplete});

  @override
  State<FireDeleteOverlay> createState() => _FireDeleteOverlayState();
}

class _FireDeleteOverlayState extends State<FireDeleteOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward().then((_) {
        widget.onComplete();
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: FirePainter(progress: _controller.value),
          );
        },
      ),
    );
  }
}

class FirePainter extends CustomPainter {
  final double progress;

  FirePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    // Dim background
    final bgPaint = Paint()
      ..color = Colors.black.withValues(alpha: (progress * 0.8).clamp(0.0, 0.8));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final random = Random(42);
    final particleCount = 60;

    for (int i = 0; i < particleCount; i++) {
      final startX = (i / particleCount) * size.width;
      final speed = 0.5 + random.nextDouble() * 0.8;
      final particleProgress = (progress * speed).clamp(0.0, 1.0);

      final y = size.height - (particleProgress * size.height * 1.2);
      final xOffset = sin((progress * 10) + i) * 20;
      final x = startX + xOffset;

      final radius = (1.0 - particleProgress) * (15.0 + random.nextDouble() * 20.0);
      final alpha = (1.0 - particleProgress).clamp(0.0, 1.0);

      final color = i % 3 == 0
          ? AppColors.primary9.withValues(alpha: alpha)
          : (i % 3 == 1
              ? AppColors.danger.withValues(alpha: alpha)
              : AppColors.primary10.withValues(alpha: alpha));

      final paint = Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawCircle(Offset(x, y), radius.clamp(0.0, 50.0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant FirePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
