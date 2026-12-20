import 'dart:math' as math;

import 'package:alir_ui_showcase/widgets/liquid_glass.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/material.dart';

/// Floating Liquid Glass segmented tab bar replicating the reference video's
/// top center capsule (`[ 关注 | 推荐 ]`):
/// - Outer translucent Liquid Glass capsule with Fresnel specular rim & refraction
/// - Inner tinted Liquid Glass active pill that glides along [controller.animation]
///   with velocity-based elastic stretch
/// - Press-down jelly expansion & touch-tracking radial light bloom
/// - Automatically scrolls horizontally if there are more tabs than fit
class LiquidGlassTabBar extends StatefulWidget {
  const LiquidGlassTabBar({
    super.key,
    required this.controller,
    required this.labels,
    this.onTap,
    this.height = 44.0,
    this.activePillColor,
  });

  final TabController controller;
  final List<String> labels;
  final ValueChanged<int>? onTap;
  final double height;
  final Color? activePillColor;

  @override
  State<LiquidGlassTabBar> createState() => _LiquidGlassTabBarState();
}

class _LiquidGlassTabBarState extends State<LiquidGlassTabBar>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _pressScaleController;
  late final AnimationController _pressGlowController;

  late List<GlobalKey> _tabKeys;
  List<double> _tabLefts = const [];
  List<double> _tabWidths = const [];

  Alignment _touchAlignment = Alignment.center;
  int? _pressedIndex;
  double _lastAnimValue = 0.0;
  double _stretchAmount = 0.0;

  @override
  void initState() {
    super.initState();
    _tabKeys = List.generate(widget.labels.length, (_) => GlobalKey());
    _lastAnimValue = widget.controller.index.toDouble();
    _pressScaleController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
    _pressGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 260),
    );
    widget.controller.animation?.addListener(_onTabAnimationTick);
    widget.controller.addListener(_onTabIndexChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureTabs());
  }

  @override
  void didUpdateWidget(LiquidGlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.animation?.removeListener(_onTabAnimationTick);
      oldWidget.controller.removeListener(_onTabIndexChanged);
      widget.controller.animation?.addListener(_onTabAnimationTick);
      widget.controller.addListener(_onTabIndexChanged);
    }
    if (oldWidget.labels.length != widget.labels.length) {
      _tabKeys = List.generate(widget.labels.length, (_) => GlobalKey());
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureTabs());
    }
  }

  @override
  void dispose() {
    widget.controller.animation?.removeListener(_onTabAnimationTick);
    widget.controller.removeListener(_onTabIndexChanged);
    _scrollController.dispose();
    _pressScaleController.dispose();
    _pressGlowController.dispose();
    super.dispose();
  }

  void _onTabAnimationTick() {
    final double current =
        widget.controller.animation?.value ??
        widget.controller.index.toDouble();
    final double delta = (current - _lastAnimValue).abs();
    _lastAnimValue = current;
    final double nextStretch = (delta * 2.2).clamp(0.0, 0.14);
    _stretchAmount = _stretchAmount * 0.65 + nextStretch * 0.35;
    if (mounted) {
      setState(() {});
    }
  }

  void _onTabIndexChanged() {
    _scrollToActiveTab(widget.controller.index);
  }

  void _measureTabs() {
    if (!mounted) return;
    final List<double> lefts = [];
    final List<double> widths = [];
    double cursor = 0.0;
    for (final key in _tabKeys) {
      final RenderBox? box =
          key.currentContext?.findRenderObject() as RenderBox?;
      final double w = box?.size.width ?? 60.0;
      lefts.add(cursor);
      widths.add(w);
      cursor += w;
    }
    if (lefts.length == widget.labels.length) {
      setState(() {
        _tabLefts = lefts;
        _tabWidths = widths;
      });
      _scrollToActiveTab(widget.controller.index, animate: false);
    }
  }

  void _scrollToActiveTab(int index, {bool animate = true}) {
    if (!_scrollController.hasClients ||
        index < 0 ||
        index >= _tabLefts.length) {
      return;
    }
    final double viewport = _scrollController.position.viewportDimension;
    final double maxExtent = _scrollController.position.maxScrollExtent;
    if (maxExtent <= 0) return;
    final double tabCenter = _tabLefts[index] + _tabWidths[index] * 0.5;
    final double target = (tabCenter - viewport * 0.5).clamp(0.0, maxExtent);
    if (animate) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  void _animateOuterScale(double target) {
    final simulation = SpringSimulation(
      kLiquidGlassPressSpring,
      _pressScaleController.value,
      target,
      _pressScaleController.velocity,
    );
    _pressScaleController.animateWith(simulation);
  }

  void _updateTouchAlignment(Offset localPos) {
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.isEmpty) return;
    final double nx = ((localPos.dx / box.size.width) * 2.0 - 1.0).clamp(
      -1.0,
      1.0,
    );
    final double ny = ((localPos.dy / box.size.height) * 2.0 - 1.0).clamp(
      -1.0,
      1.0,
    );
    _touchAlignment = Alignment(nx, ny);
  }

  bool _isScrubbing = false;
  double? _scrubValue;
  double _pointerDownDx = 0.0;

  double? _dxToTabValue(double localDx) {
    if (_tabLefts.isEmpty || _tabWidths.isEmpty) return null;
    final double scrollOff =
        _scrollController.hasClients ? _scrollController.offset : 0.0;
    final double x = localDx - 3.0 + scrollOff;
    for (int i = 0; i < _tabLefts.length; i++) {
      final double center = _tabLefts[i] + _tabWidths[i] / 2;
      if (i == 0 && x <= center) return 0.0;
      if (i == _tabLefts.length - 1 && x >= center) {
        return (_tabLefts.length - 1).toDouble();
      }
      if (i + 1 < _tabLefts.length) {
        final double nextCenter = _tabLefts[i + 1] + _tabWidths[i + 1] / 2;
        if (x >= center && x <= nextCenter) {
          final double span = math.max(1.0, nextCenter - center);
          return i + ((x - center) / span).clamp(0.0, 1.0);
        }
      }
    }
    return null;
  }

  void _handlePointerDown(PointerDownEvent event) {
    _pointerDownDx = event.localPosition.dx;
    _isScrubbing = false;
    _scrubValue = null;
    _updateTouchAlignment(event.localPosition);
    _animateOuterScale(1.03);
    _pressGlowController.forward();
  }

  void _handlePointerMove(PointerMoveEvent event) {
    _updateTouchAlignment(event.localPosition);
    if (!_isScrubbing && (event.localPosition.dx - _pointerDownDx).abs() > 6.0) {
      _isScrubbing = true;
    }
    if (_isScrubbing) {
      final double? v = _dxToTabValue(event.localPosition.dx);
      if (v != null) {
        final int prevIdx = (_scrubValue ?? widget.controller.index.toDouble()).round();
        final int nextIdx = v.round();
        if (nextIdx != prevIdx) {
          liquidGlassHaptic();
        }
        final double delta = (v - (_scrubValue ?? v)).abs();
        _stretchAmount =
            _stretchAmount * 0.58 + (delta * 2.8).clamp(0.0, 0.22) * 0.42;
        _scrubValue = v;
      }
    }
    if (mounted) setState(() {});
  }

  void _handlePointerEnd({bool commit = true}) {
    if (commit && _isScrubbing && _scrubValue != null) {
      final int target = _scrubValue!.round().clamp(0, widget.labels.length - 1);
      if (target != widget.controller.index) {
        widget.controller.animateTo(target);
      }
      widget.onTap?.call(target);
      liquidGlassHaptic();
    }
    _isScrubbing = false;
    _scrubValue = null;
    _pressedIndex = null;
    _animateOuterScale(1.0);
    _pressGlowController.reverse();
    if (mounted) setState(() {});
  }

  (double left, double width) _interpolatedPillGeometry(double animValue) {
    if (_tabLefts.isEmpty || _tabWidths.isEmpty) {
      return (0.0, 0.0);
    }
    final int maxIndex = _tabLefts.length - 1;
    final double clamped = animValue.clamp(0.0, maxIndex.toDouble());
    final int lower = clamped.floor();
    final int upper = clamped.ceil();
    final double t = clamped - lower;
    final double left = _tabLefts[lower] + (_tabLefts[upper] - _tabLefts[lower]) * t;
    final double width = _tabWidths[lower] + (_tabWidths[upper] - _tabWidths[lower]) * t;
    return (left, width);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = ColorScheme.of(context);
    final bool isDark = colorScheme.brightness == Brightness.dark;
    final double animValue =
        _scrubValue ??
        widget.controller.animation?.value ??
        widget.controller.index.toDouble();
    final (double pillLeft, double pillWidth) = _interpolatedPillGeometry(
      animValue,
    );

    // Tinted active pill color inspired by the reference video's warm glowing pill,
    // harmoniously derived from the user's selected theme primary color.
    final Color activeTint =
        widget.activePillColor ??
        Color.lerp(
          colorScheme.primary,
          isDark ? Colors.white : const Color(0xFFFF6E7F),
          isDark ? 0.16 : 0.12,
        )!;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _handlePointerDown,
      onPointerMove: _handlePointerMove,
      onPointerUp: (_) => _handlePointerEnd(commit: true),
      onPointerCancel: (_) => _handlePointerEnd(commit: false),
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _pressScaleController,
          _pressGlowController,
        ]),
        builder: (context, child) {
          final double press = _pressGlowController.value;
          final double pillHeight = widget.height - 6.0;
          final double stretchX = 1.0 + _stretchAmount + 0.09 * press;
          final double stretchY = 1.0 - _stretchAmount * 0.28 + 0.08 * press;

          return Transform.scale(
            scale: _pressScaleController.value,
            child: LiquidGlassSurface(
              height: widget.height,
              borderRadius: BorderRadius.all(
                Radius.circular(widget.height / 2),
              ),
              pressProgress: press,
              touchAlignment: _touchAlignment,
              padding: const EdgeInsets.all(3.0),
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    if (pillWidth > 0)
                      Positioned(
                        left: pillLeft,
                        width: pillWidth,
                        height: pillHeight,
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.diagonal3Values(
                            stretchX,
                            stretchY,
                            1.0,
                          ),
                          child: _ActiveTabGlassPill(
                            height: pillHeight,
                            tintColor: activeTint,
                            isDark: isDark,
                            pressProgress: press,
                          ),
                        ),
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0; i < widget.labels.length; i++)
                          _buildTabItem(
                            index: i,
                            label: widget.labels[i],
                            animValue: animValue,
                            colorScheme: colorScheme,
                            isDark: isDark,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTabItem({
    required int index,
    required String label,
    required double animValue,
    required ColorScheme colorScheme,
    required bool isDark,
  }) {
    final double selection = (1.0 - (animValue - index).abs()).clamp(0.0, 1.0);
    final bool isPressed = _pressedIndex == index;
    final Color unselectedColor = isDark
        ? Colors.white.withValues(alpha: 0.90)
        : Colors.black.withValues(alpha: 0.86);
    final Color textColor = Color.lerp(
      unselectedColor,
      Colors.white,
      selection,
    )!;
    final List<Shadow> shadows = selection > 0.45
        ? const [
            Shadow(color: Color(0x66000000), blurRadius: 4.0),
          ]
        : LiquidGlassContrast.foregroundShadows(isDark);

    return GestureDetector(
      key: _tabKeys[index],
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        if (_pressedIndex != index) {
          setState(() => _pressedIndex = index);
        }
      },
      onTapUp: (_) {
        if (_pressedIndex == index) {
          setState(() => _pressedIndex = null);
        }
      },
      onTapCancel: () {
        if (_pressedIndex == index) {
          setState(() => _pressedIndex = null);
        }
      },
      onTap: () {
        liquidGlassHaptic();
        if (widget.controller.index != index) {
          widget.controller.animateTo(index);
        }
        widget.onTap?.call(index);
      },
      child: AnimatedScale(
        scale: isPressed ? 0.94 : (1.0 + 0.03 * selection),
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Container(
          height: widget.height - 6.0,
          constraints: const BoxConstraints(minWidth: 56.0),
          padding: const EdgeInsets.symmetric(horizontal: 15.0),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 14.0,
              height: 1.1,
              fontWeight: selection > 0.5 ? FontWeight.w600 : FontWeight.w500,
              color: textColor,
              shadows: shadows,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveTabGlassPill extends StatelessWidget {
  const _ActiveTabGlassPill({
    required this.height,
    required this.tintColor,
    required this.isDark,
    required this.pressProgress,
  });

  final double height;
  final Color tintColor;
  final bool isDark;
  final double pressProgress;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.all(Radius.circular(height / 2));
    final double p = pressProgress.clamp(0.0, 1.0);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tintColor.withValues(alpha: (isDark ? 0.86 : 0.90) + 0.08 * p),
            Color.lerp(
              tintColor,
              Colors.white,
              isDark ? 0.14 : 0.22,
            )!.withValues(alpha: (isDark ? 0.76 : 0.80) + 0.10 * p),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: (isDark ? 0.45 : 0.68) + 0.18 * p),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: tintColor.withValues(alpha: (isDark ? 0.40 : 0.32) + 0.14 * p),
            blurRadius: 12 + 4 * p,
            spreadRadius: -1,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: 0.36 + 0.14 * p),
                Colors.white.withValues(alpha: 0.0),
                Colors.white.withValues(alpha: 0.12 + 0.06 * p),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Computes the vertical clearance needed by a floating Liquid Glass top bar.
double liquidGlassTopBarClearance(BuildContext context) {
  final double statusTop = MediaQuery.viewPaddingOf(context).top;
  return statusTop + 58.0;
}

/// Helper for dual-icon glass pill (e.g. Search + Messages on the right of the
/// top bar, mirroring the reference video's paired glass capsule).
class LiquidGlassActionPill extends StatelessWidget {
  const LiquidGlassActionPill({
    super.key,
    required this.children,
    this.height = 44.0,
  });

  final List<Widget> children;
  final double height;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      height: height,
      borderRadius: BorderRadius.all(Radius.circular(height / 2)),
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// Compact press-responsive icon button designed to live inside a
/// [LiquidGlassActionPill] without double-blurring.
class LiquidGlassPillIconAction extends StatefulWidget {
  const LiquidGlassPillIconAction({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 36.0,
  });

  final Widget icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;

  @override
  State<LiquidGlassPillIconAction> createState() =>
      _LiquidGlassPillIconActionState();
}

class _LiquidGlassPillIconActionState extends State<LiquidGlassPillIconAction>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scaleController;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _scaleController.animateWith(
      SpringSimulation(
        kLiquidGlassPressSpring,
        _scaleController.value,
        target,
        _scaleController.velocity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    Widget child = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        setState(() => _pressed = true);
        _animateTo(1.14);
      },
      onPointerUp: (_) {
        setState(() => _pressed = false);
        _animateTo(1.0);
      },
      onPointerCancel: (_) {
        setState(() => _pressed = false);
        _animateTo(1.0);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          liquidGlassHaptic();
          widget.onTap();
        },
        child: AnimatedBuilder(
          animation: _scaleController,
          builder: (context, child) {
            final double s = math.max(0.8, _scaleController.value);
            return Transform.scale(scale: s, child: child);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _pressed
                  ? Colors.white.withValues(alpha: isDark ? 0.18 : 0.42)
                  : Colors.transparent,
            ),
            alignment: Alignment.center,
            child: widget.icon,
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      child = Tooltip(message: widget.tooltip!, child: child);
    }
    return child;
  }
}
