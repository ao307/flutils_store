import 'package:flutter/widgets.dart';

/// A shine that passes over [child] again and again. It has its own clock, so
/// nothing else is drawn again for it.
class SlideShine extends StatefulWidget {
  /// Creates the shine; with [active] off, [child] shows as it is.
  const SlideShine({
    super.key,
    required this.active,
    required this.duration,
    required this.color,
    required this.child,
  });

  /// Whether it runs.
  final bool active;

  /// The time from one pass to the next.
  final Duration duration;

  /// The colour of the text; the text rests a little fainter than it.
  final Color color;

  /// What it passes over.
  final Widget child;

  @override
  State<SlideShine> createState() => _SlideShineState();
}

class _SlideShineState extends State<SlideShine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(vsync: this, duration: widget.duration);
    _follow();
  }

  @override
  void didUpdateWidget(SlideShine old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active || old.duration != widget.duration) {
      _clock.duration = widget.duration;
      _follow();
    }
  }

  void _follow() {
    if (widget.active && widget.duration > Duration.zero) {
      _clock.repeat();
    } else {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    final faint = widget.color.withValues(alpha: 0.72);
    return AnimatedBuilder(
      animation: _clock,
      child: widget.child,
      builder: (context, child) {
        // From before the start to past the end, then a rest out of sight.
        final at = _clock.value * 4 - 1.5;
        final x = rtl ? -at : at;
        return ShaderMask(
          blendMode: BlendMode.modulate,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(x - 0.6, 0),
            end: Alignment(x + 0.6, 0),
            colors: [
              _onlyAlpha(faint),
              _onlyAlpha(widget.color),
              _onlyAlpha(faint),
            ],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }

  /// White, so an icon or a picture in the label keeps its own colours.
  static Color _onlyAlpha(Color color) =>
      const Color(0xFFFFFFFF).withValues(alpha: color.a);
}
