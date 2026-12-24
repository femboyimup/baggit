part of '../main.dart';

// ============================================================================
// KOMPONEN REUSABLE MATERIAL 3 EXPRESSIVE
// ============================================================================
class _ScallopClipper extends CustomClipper<Path> {
  final int lobes;
  final double depth;

  const _ScallopClipper({this.lobes = 8, this.depth = 0.08});

  @override
  Path getClip(Size size) {
    final path = Path();
    final cx = size.width / 2;
    final cy = size.height / 2;
    final baseRadius = math.min(cx, cy) * (1 - depth);
    final amp = math.min(cx, cy) * depth;
    const steps = 120;
    for (int i = 0; i <= steps; i++) {
      final theta = (i / steps) * math.pi * 2;
      final r = baseRadius + math.sin(theta * lobes) * amp;
      final x = cx + r * math.cos(theta);
      final y = cy + r * math.sin(theta);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _ScallopClipper oldClipper) =>
      oldClipper.lobes != lobes || oldClipper.depth != depth;
}

class BaggitShapeBadge extends StatelessWidget {
  final double size;
  final Color color;
  final Color iconColor;
  final IconData icon;
  final int sides;
  final double depth;

  const BaggitShapeBadge({
    super.key,
    required this.size,
    required this.color,
    required this.iconColor,
    required this.icon,
    this.sides = 8,
    this.depth = 0.075,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: BaggitMotion.spatialMedium,
      curve: BaggitMotion.spatialSpring,
      width: size,
      height: size,
      child: ClipPath(
        clipper: _ScallopClipper(lobes: sides, depth: depth),
        child: Container(
          color: color,
          alignment: Alignment.center,
          child: Icon(icon, size: size * 0.48, color: iconColor),
        ),
      ),
    );
  }
}

class BaggitExpressiveLoader extends StatefulWidget {
  final double size;
  final Color? color;

  const BaggitExpressiveLoader({super.key, this.size = 32, this.color});

  @override
  State<BaggitExpressiveLoader> createState() => _BaggitExpressiveLoaderState();
}

class _BaggitExpressiveLoaderState extends State<BaggitExpressiveLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color ?? Theme.of(context).colorScheme.primary;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final angle = _ctrl.value * math.pi * 2;
        final scale = 0.92 + math.sin(_ctrl.value * math.pi * 2) * 0.08;
        return Transform.rotate(
          angle: angle,
          child: Transform.scale(
            scale: scale,
            child: ClipPath(
              clipper: const _ScallopClipper(lobes: 6, depth: 0.14),
              child: Container(
                width: widget.size,
                height: widget.size,
                color: c,
              ),
            ),
          ),
        );
      },
    );
  }
}

class BaggitStatusChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;

  const BaggitStatusChip({
    super.key,
    required this.label,
    this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: backgroundColor,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foregroundColor),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BaggitGroupedCard extends StatelessWidget {
  final int index;
  final int totalCount;
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsetsGeometry padding;

  const BaggitGroupedCard({
    super.key,
    required this.index,
    required this.totalCount,
    required this.child,
    this.onTap,
    this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = BaggitShapes.groupedBorder(index, totalCount);
    return Material(
      color: color ?? cs.surfaceContainerLow,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class BaggitPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double height;

  const BaggitPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.isLoading = false,
    this.backgroundColor,
    this.foregroundColor,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          minimumSize: Size.fromHeight(height),
          shape: const StadiumBorder(),
        ),
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const BaggitExpressiveLoader(size: 24, color: Colors.white)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
