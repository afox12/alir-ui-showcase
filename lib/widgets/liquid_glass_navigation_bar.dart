import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:alir_ui_showcase/widgets/liquid_glass.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/material.dart';

/// Destination descriptor for [LiquidGlassNavigationBar].
class LiquidGlassNavDestination {
  const LiquidGlassNavDestination({
    required this.label,
    required this.icon,
    this.selectedIcon,
  });

  final String label;
  final Widget icon;
  final Widget? selectedIcon;
}

/// Floating iOS 26–style Liquid Glass bottom navigation dock replicating the
/// reference video:
/// - Main floating glass capsule with backdrop blur, refraction, and Fresnel rim
/// - Sliding inner Liquid Glass lens behind the active destination with
///   spring physics and velocity-driven horizontal stretch
/// - Press-and-hold lens inflation, touch-tracking radial light bloom, and
///   continuous horizontal drag-to-scrub across tabs
/// - Optional detached circular Liquid Glass action button on the right
class LiquidGlassNavigationBar extends StatefulWidget {
  const LiquidGlassNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.destinations,
    required this.onDestinationSelected,
    this.onScrubProgress,
    this.onScrubEnd,
    this.trailingAction,
    this.isCollapsed = false,
    this.hideLabel = false,
    this.onExpandTap,
    this.bottomPadding = 10.0,
    this.height = 62.0,
  }) : assert(destinations.length >= 2);

  final int selectedIndex;
  final List<LiquidGlassNavDestination> destinations;
  final ValueChanged<int> onDestinationSelected;
  final ValueChanged<double>? onScrubProgress;
  final ValueChanged<int>? onScrubEnd;
  final Widget? trailingAction;
  final bool isCollapsed;
  final bool hideLabel;
  final VoidCallback? onExpandTap;
  final double bottomPadding;
  final double height;

  @override
  State<LiquidGlassNavigationBar> createState() =>
      _LiquidGlassNavigationBarState();
}

class _LiquidGlassNavigationBarState extends State<LiquidGlassNavigationBar>
    with TickerProviderStateMixin {
  late final AnimationController _lensIndexController;
  late final AnimationController _pressScaleController;
  late final AnimationController _pressGlowController;
  late final AnimationController _collapseController;
  late final AnimationController _overscrollController;

  static const SpringDescription _kCollapseSpring = SpringDescription(
    mass: 1.0,
    stiffness: 300.0,
    damping: 26.0,
  );
  static const double _kCollapsedSize = 56.0;

  bool _isDragging = false;
  bool _isPressed = false;
  double _pointerDownDx = 0.0;
  int _hoveredIndex = 0;
  Alignment _touchAlignment = Alignment.center;
  double _lastLensValue = 0.0;
  double _stretchAmount = 0.0;
  double? _pendingScrubProgress;
  bool _scrubFrameScheduled = false;

  static const double _kDockInset = 4.0;
  static const double _kSlotWidth = 84.0;

  @override
  void initState() {
    super.initState();
    _hoveredIndex = widget.selectedIndex;
    _lastLensValue = widget.selectedIndex.toDouble();
    _lensIndexController = AnimationController.unbounded(
      vsync: this,
      value: widget.selectedIndex.toDouble(),
    )..addListener(_onLensTick);

    _pressScaleController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
    _pressGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 280),
    );
    _collapseController = AnimationController.unbounded(
      vsync: this,
      value: widget.isCollapsed ? 1.0 : 0.0,
    );
    _overscrollController = AnimationController.unbounded(
      vsync: this,
      value: 0.0,
    );
  }

  @override
  void didUpdateWidget(LiquidGlassNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex && !_isDragging) {
      _hoveredIndex = widget.selectedIndex;
      _animateLensTo(widget.selectedIndex.toDouble());
    }
    if (oldWidget.isCollapsed != widget.isCollapsed) {
      if (widget.isCollapsed && _isPressed) {
        _handlePointerCancel();
      }
      final simulation = SpringSimulation(
        _kCollapseSpring,
        _collapseController.value,
        widget.isCollapsed ? 1.0 : 0.0,
        _collapseController.velocity,
      );
      _collapseController.animateWith(simulation);
    }
  }

  @override
  void dispose() {
    _lensIndexController
      ..removeListener(_onLensTick)
      ..dispose();
    _pressScaleController.dispose();
    _pressGlowController.dispose();
    _collapseController.dispose();
    _overscrollController.dispose();
    super.dispose();
  }

  void _onLensTick() {
    final double current = _lensIndexController.value;
    final double delta = (current - _lastLensValue).abs();
    _lastLensValue = current;
    final double nextStretch = (delta * 3.2).clamp(0.0, 0.22);
    _stretchAmount = _stretchAmount * 0.60 + nextStretch * 0.40;
  }

  double _rubberBand(double over) {
    return (over * 12.0) / (1.0 + over.abs() * 1.6);
  }

  double _localXToRawIndex(double localDx, double dockWidth) {
    final double innerWidth = math.max(1.0, dockWidth - _kDockInset * 2);
    final double slotWidth = innerWidth / widget.destinations.length;
    return (localDx - _kDockInset) / slotWidth - 0.5;
  }

  void _animateLensTo(double target) {
    final simulation = SpringSimulation(
      kLiquidGlassSlideSpring,
      _lensIndexController.value,
      target,
      _lensIndexController.velocity,
    );
    _lensIndexController.animateWith(simulation);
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

  void _springOverscrollBack() {
    if (_overscrollController.value.abs() < 0.05) {
      _overscrollController.value = 0.0;
      return;
    }
    final simulation = SpringSimulation(
      kLiquidGlassPressSpring,
      _overscrollController.value,
      0.0,
      _overscrollController.velocity,
    );
    _overscrollController.animateWith(simulation);
  }

  double _dockWidth(double maxAvailableWidth) {
    final double preferred =
        widget.destinations.length * _kSlotWidth + _kDockInset * 2;
    return math.min(preferred, maxAvailableWidth);
  }

  double _localXToIndex(double localDx, double dockWidth) {
    final double innerWidth = math.max(1.0, dockWidth - _kDockInset * 2);
    final double slotWidth = innerWidth / widget.destinations.length;
    final double raw = (localDx - _kDockInset) / slotWidth - 0.5;
    return raw.clamp(0.0, (widget.destinations.length - 1).toDouble());
  }

  void _updateTouchAlignment(Offset localPos, double dockWidth) {
    final double nx = ((localPos.dx / math.max(1.0, dockWidth)) * 2.0 - 1.0)
        .clamp(-1.0, 1.0);
    final double ny = ((localPos.dy / widget.height) * 2.0 - 1.0).clamp(
      -1.0,
      1.0,
    );
    _touchAlignment = Alignment(nx, ny);
  }

  void _handlePointerDown(PointerDownEvent event, double dockWidth) {
    _isPressed = true;
    _isDragging = false;
    _pointerDownDx = event.localPosition.dx;
    _updateTouchAlignment(event.localPosition, dockWidth);
    _animateOuterScale(1.025);
    _pressGlowController.forward();

    final int tappedIndex = _localXToIndex(
      event.localPosition.dx,
      dockWidth,
    ).round();
    _hoveredIndex = tappedIndex;
    if (tappedIndex != widget.selectedIndex) {
      _animateLensTo(tappedIndex.toDouble());
    }
    setState(() {});
  }

  void _scheduleScrubProgress(double continuousIndex) {
    _pendingScrubProgress = continuousIndex;
    if (_scrubFrameScheduled) return;
    _scrubFrameScheduled = true;
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      _scrubFrameScheduled = false;
      final value = _pendingScrubProgress;
      _pendingScrubProgress = null;
      if (mounted && _isDragging && value != null) {
        widget.onScrubProgress?.call(value);
      }
    });
  }

  void _handlePointerMove(PointerMoveEvent event, double dockWidth) {
    if (!_isPressed) return;
    _updateTouchAlignment(event.localPosition, dockWidth);

    final double rawIndex = _localXToRawIndex(
      event.localPosition.dx,
      dockWidth,
    );
    final double maxIdx = (widget.destinations.length - 1).toDouble();
    final double continuousIndex = rawIndex.clamp(0.0, maxIdx);
    final double over = rawIndex < 0.0
        ? rawIndex
        : (rawIndex > maxIdx ? rawIndex - maxIdx : 0.0);
    final double nextOverscroll = _rubberBand(over);
    final int nextHover = continuousIndex.round();

    // 使用相对按下的累计位移（而非单帧 delta），避免高刷/高DPI鼠标或慢速拖动时单帧位移 < 1.5px 导致滑块卡在原地
    if (!_isDragging &&
        (event.localPosition.dx - _pointerDownDx).abs() > 3.0) {
      _isDragging = true;
      _lensIndexController.stop();
    }

    if (_isDragging) {
      // Setting controller.value notifies AnimatedBuilder directly without
      // triggering a redundant full-widget setState at 240-360Hz touch rate.
      _overscrollController.value = nextOverscroll;
      _lensIndexController.value = continuousIndex;
      _scheduleScrubProgress(continuousIndex);
      if (nextHover != _hoveredIndex) {
        _hoveredIndex = nextHover;
        liquidGlassHaptic();
      }
    }
  }

  void _handlePointerUp(PointerUpEvent event, double dockWidth) {
    if (!_isPressed) return;
    final bool wasDragging = _isDragging;
    final int targetIndex = _localXToIndex(
      event.localPosition.dx,
      dockWidth,
    ).round();

    _isPressed = false;
    _isDragging = false;
    _springOverscrollBack();
    _pendingScrubProgress = null;
    _hoveredIndex = targetIndex;
    _animateOuterScale(1.0);
    _pressGlowController.reverse();
    _animateLensTo(targetIndex.toDouble());

    liquidGlassHaptic();
    if (wasDragging && widget.onScrubEnd != null) {
      widget.onScrubEnd!(targetIndex);
    } else {
      widget.onDestinationSelected(targetIndex);
    }
    setState(() {});
  }

  void _handlePointerCancel() {
    if (!_isPressed) return;
    final bool wasDragging = _isDragging;
    _isPressed = false;
    _isDragging = false;
    _springOverscrollBack();
    _pendingScrubProgress = null;
    _hoveredIndex = widget.selectedIndex;
    _animateOuterScale(1.0);
    _pressGlowController.reverse();
    _animateLensTo(widget.selectedIndex.toDouble());
    if (wasDragging) {
      widget.onScrubEnd?.call(widget.selectedIndex);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets viewPadding = MediaQuery.viewPaddingOf(context);
    final ColorScheme colorScheme = ColorScheme.of(context);
    final bool isDark = colorScheme.brightness == Brightness.dark;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double trailingReserve = widget.trailingAction != null ? 68.0 : 0.0;
    final double availableDockWidth =
        screenWidth - viewPadding.horizontal - 24.0 - trailingReserve;
    final double maxDockWidth = availableDockWidth.clamp(80.0, 420.0);
    final double dockWidth = _dockWidth(maxDockWidth);
    final double innerWidth = math.max(1.0, dockWidth - _kDockInset * 2);
    final double slotWidth = innerWidth / widget.destinations.length;
    final double effectiveHeight = widget.hideLabel ? 56.0 : widget.height;
    final double lensHeight = effectiveHeight - _kDockInset * 2;

    final double fullRowWidth =
        dockWidth + (widget.trailingAction != null ? 12.0 + _kCollapsedSize : 0.0);
    final double spreadRowWidth = math.max(
      fullRowWidth,
      screenWidth - viewPadding.horizontal - 24.0,
    );

    return ExcludeSemantics(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          viewPadding.left + 12.0,
          0.0,
          viewPadding.right + 12.0,
          widget.bottomPadding + viewPadding.bottom,
        ),
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _lensIndexController,
            _pressScaleController,
            _pressGlowController,
            _collapseController,
            _overscrollController,
            liquidGlassBottomLayout,
            liquidGlassCollapseToSides,
          ]),
          builder: (context, trailingChild) {
            final double rawT = _collapseController.value;
            final double t = rawT.clamp(0.0, 1.0);
            final bool alwaysSides = liquidGlassBottomLayout.value == 'sides';
            final double targetRowWidth = alwaysSides
                ? spreadRowWidth
                : (liquidGlassCollapseToSides.value
                      ? lerpDouble(fullRowWidth, spreadRowWidth, t)!
                      : fullRowWidth);
              final double currentWidth = lerpDouble(
                dockWidth,
                _kCollapsedSize,
                rawT,
              )!.clamp(_kCollapsedSize - 4.0, dockWidth + 10.0);
              final double currentHeight = lerpDouble(
                effectiveHeight,
                _kCollapsedSize,
                rawT,
              )!.clamp(_kCollapsedSize - 2.0, effectiveHeight + 4.0);

            final double press = _pressGlowController.value;
            final double lensPos = _lensIndexController.value.clamp(
              0.0,
              (widget.destinations.length - 1).toDouble(),
            );
            final double overscrollX = _overscrollController.value;
            final double lensLeft = lensPos * slotWidth;
            final double stretchX = 1.0 + _stretchAmount + 0.11 * press;
            final double stretchY =
                1.0 - _stretchAmount * 0.28 + 0.12 * press;
            final double dockStretchX =
                _pressScaleController.value + (overscrollX.abs() / 220.0);
            final double dockStretchY =
                _pressScaleController.value - (overscrollX.abs() / 560.0);

            final double expandedOpacity = (1.0 - t * 2.2).clamp(0.0, 1.0);
            final double collapsedOpacity = ((t - 0.32) / 0.68).clamp(0.0, 1.0);
            final int activeIdx = widget.selectedIndex.clamp(
              0,
              widget.destinations.length - 1,
            );
            final LiquidGlassNavDestination activeDest =
                widget.destinations[activeIdx];
            final Color collapsedIconColor = isDark
                ? Colors.white.withValues(alpha: 0.94)
                : Colors.black.withValues(alpha: 0.86);

            final Widget dockPill = Transform.translate(
              offset: Offset(overscrollX * (1.0 - t), 0.0),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.diagonal3Values(
                  dockStretchX,
                  dockStretchY,
                  1.0,
                ),
                child: LiquidGlassSurface(
                  width: currentWidth,
                  height: currentHeight,
                  borderRadius: BorderRadius.all(
                    Radius.circular(currentHeight / 2),
                  ),
                  pressProgress: press,
                  touchAlignment: _touchAlignment,
                  padding: EdgeInsets.all(lerpDouble(_kDockInset, 0.0, t)!),
                  child: ClipRRect(
                    borderRadius: BorderRadius.all(
                      Radius.circular(currentHeight / 2),
                    ),
                    clipBehavior: t > 0.02 ? Clip.antiAlias : Clip.none,
                    child: Stack(
                      clipBehavior: t > 0.02 ? Clip.hardEdge : Clip.none,
                      alignment: Alignment.centerLeft,
                    children: [
                      if (expandedOpacity > 0.01)
                        Opacity(
                          opacity: expandedOpacity,
                          child: OverflowBox(
                            alignment: Alignment.centerLeft,
                            minWidth: innerWidth,
                            maxWidth: innerWidth,
                            minHeight: lensHeight,
                            maxHeight: lensHeight,
                            child: Transform.scale(
                              scale: 1.0 - 0.10 * t,
                              alignment: Alignment.centerLeft,
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.centerLeft,
                                children: [
                                  Positioned(
                                    left: lensLeft,
                                    width: slotWidth,
                                    height: lensHeight,
                                    child: Transform(
                                      alignment: Alignment.center,
                                      transform: Matrix4.diagonal3Values(
                                        stretchX,
                                        stretchY,
                                        1.0,
                                      ),
                                      child: _LiquidGlassDockLens(
                                        height: lensHeight,
                                        isDark: isDark,
                                        pressProgress: press,
                                        primaryColor: colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (
                                        int i = 0;
                                        i < widget.destinations.length;
                                        i++
                                      )
                                        Expanded(
                                          child: _buildDestinationItem(
                                            index: i,
                                            destination:
                                                widget.destinations[i],
                                            lensPos: lensPos,
                                            press: press,
                                            colorScheme: colorScheme,
                                            isDark: isDark,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (collapsedOpacity > 0.01)
                        Center(
                          child: Opacity(
                            opacity: collapsedOpacity,
                            child: Transform.scale(
                              scale: lerpDouble(0.76, 1.0, collapsedOpacity)!,
                              child: IconTheme.merge(
                                data: IconThemeData(
                                  size: 24.0,
                                  color: collapsedIconColor,
                                  shadows:
                                      LiquidGlassContrast.foregroundShadows(
                                        isDark,
                                      ),
                                ),
                                child:
                                    activeDest.selectedIcon ?? activeDest.icon,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            );

            final Widget interactiveDock = widget.isCollapsed || t > 0.5
                ? GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => _animateOuterScale(0.92),
                    onTapUp: (_) {
                      _animateOuterScale(1.0);
                      liquidGlassHaptic();
                      widget.onExpandTap?.call();
                    },
                    onTapCancel: () => _animateOuterScale(1.0),
                    child: Semantics(
                      button: true,
                      label: '展开导航栏',
                      child: dockPill,
                    ),
                  )
                : Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) => _handlePointerDown(e, dockWidth),
                    onPointerMove: (e) => _handlePointerMove(e, dockWidth),
                    onPointerUp: (e) => _handlePointerUp(e, dockWidth),
                    onPointerCancel: (_) => _handlePointerCancel(),
                    child: dockPill,
                  );

            return SizedBox(
              width: targetRowWidth,
              height: effectiveHeight,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    left: 0,
                    child: interactiveDock,
                  ),
                  if (trailingChild != null)
                    Positioned(
                      right: 0,
                      child: trailingChild,
                    ),
                ],
              ),
            );
          },
          child: widget.trailingAction,
        ),
      ),
    );
  }

  Widget _buildDestinationItem({
    required int index,
    required LiquidGlassNavDestination destination,
    required double lensPos,
    required double press,
    required ColorScheme colorScheme,
    required bool isDark,
  }) {
    final double proximity = (1.0 - (lensPos - index).abs()).clamp(0.0, 1.0);
    final bool isSelected = proximity > 0.5;
    final Color unselectedFg = isDark
        ? Colors.white.withValues(alpha: 0.92)
        : Colors.black.withValues(alpha: 0.86);
    final Color selectedFg = isDark
        ? Color.lerp(colorScheme.primary, Colors.white, 0.32)!
        : colorScheme.primary;
    final Color fgColor = Color.lerp(unselectedFg, selectedFg, proximity)!;
    final List<Shadow> shadows = LiquidGlassContrast.foregroundShadows(isDark);

    final double itemScale = 1.0 + 0.05 * proximity + 0.11 * proximity * press;

    return Transform.scale(
      scale: itemScale,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconTheme.merge(
            data: IconThemeData(
              size: widget.hideLabel ? 25.0 : 22.0,
              color: fgColor,
              shadows: shadows,
            ),
            child: isSelected
                ? (destination.selectedIcon ?? destination.icon)
                : destination.icon,
          ),
          if (!widget.hideLabel) ...[
            const SizedBox(height: 2.0),
            Text(
              destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.1,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: fgColor,
                shadows: shadows,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LiquidGlassDockLens extends StatelessWidget {
  const _LiquidGlassDockLens({
    required this.height,
    required this.isDark,
    required this.pressProgress,
    required this.primaryColor,
  });

  final double height;
  final bool isDark;
  final double pressProgress;
  final Color primaryColor;

  @override
  Widget build(BuildContext context) {
    final double p = pressProgress.clamp(0.0, 1.0);
    // Transparent interior with a luminous refractive glass rim highlight
    // along the frame edge (no nested BackdropFilter, GPU-safe).
    return CustomPaint(
      painter: _GlassRimLensPainter(
        radius: height / 2,
        isDark: isDark,
        press: p,
        primaryColor: primaryColor,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _GlassRimLensPainter extends CustomPainter {
  const _GlassRimLensPainter({
    required this.radius,
    required this.isDark,
    required this.press,
    required this.primaryColor,
  });

  final double radius;
  final bool isDark;
  final double press;
  final Color primaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Rect rect = Offset.zero & size;
    final double r = math.min(radius, size.height / 2);
    final RRect outerRRect = RRect.fromRectAndRadius(rect, Radius.circular(r));

    // Resting state: very subtle translucent indicator so active tab is clear.
    // Pressing/dragging: interior stays crystal clear (almost fully transparent)
    // so only the glowing refractive glass edge frame stands out.
    final double restFillAlpha = isDark ? 0.12 : 0.24;
    final double dragFillAlpha = isDark ? 0.03 : 0.05;
    final double fillAlpha = lerpDouble(restFillAlpha, dragFillAlpha, press)!;
    if (fillAlpha > 0.005) {
      final Paint fillPaint = Paint()
        ..color = Colors.white.withValues(alpha: fillAlpha);
      canvas.drawRRect(outerRRect, fillPaint);
    }

    // 1. Soft outer glass halo around the perimeter when dragging/pressing.
    if (press > 0.01) {
      final Paint haloPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2 * press
        ..color = Colors.white.withValues(
          alpha: (isDark ? 0.34 : 0.55) * press,
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4.0 * press);
      canvas.drawRRect(outerRRect.deflate(0.5), haloPaint);
    }

    // 2. Primary specular refractive glass rim stroke along the outer edge.
    final double strokeWidth = lerpDouble(1.0, 2.0, press)!;
    final RRect strokeRRect = outerRRect.deflate(strokeWidth / 2);
    final Color topRim = Colors.white.withValues(
      alpha: lerpDouble(isDark ? 0.42 : 0.72, 0.96, press)!,
    );
    final Color midCyan = Color.lerp(
      Colors.white,
      const Color(0xFFB8E8FF),
      0.45 * press,
    )!.withValues(alpha: lerpDouble(isDark ? 0.16 : 0.32, 0.58, press)!);
    final Color bottomRim = Color.lerp(
      Colors.white,
      primaryColor,
      0.18 * press,
    )!.withValues(alpha: lerpDouble(isDark ? 0.28 : 0.50, 0.88, press)!);

    final Paint rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.38, 0.62, 1.0],
        colors: [topRim, midCyan, midCyan, bottomRim],
      ).createShader(rect);
    canvas.drawRRect(strokeRRect, rimPaint);

    // 3. Inner bevel caustic rim (inset by ~1.8px) giving the border a curved
    //    glass-ring thickness while keeping the interior completely transparent.
    if (press > 0.05) {
      final RRect innerRRect = outerRRect.deflate(strokeWidth + 1.0);
      final Paint innerRimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..shader = LinearGradient(
          begin: Alignment.bottomRight,
          end: Alignment.topLeft,
          stops: const [0.0, 0.45, 1.0],
          colors: [
            Colors.white.withValues(alpha: (isDark ? 0.42 : 0.65) * press),
            Colors.transparent,
            Colors.white.withValues(alpha: (isDark ? 0.26 : 0.42) * press),
          ],
        ).createShader(rect);
      canvas.drawRRect(innerRRect, innerRimPaint);
    }
  }

  @override
  bool shouldRepaint(_GlassRimLensPainter oldDelegate) {
    return oldDelegate.radius != radius ||
        oldDelegate.isDark != isDark ||
        oldDelegate.press != press ||
        oldDelegate.primaryColor != primaryColor;
  }
}

/// 横屏 / 桌面端液态玻璃侧边导航栏（与手机端 [LiquidGlassNavigationBar] 同源视觉语言）：
/// - 顶部悬浮头像 + 独立圆形液态玻璃搜索按钮；
/// - 纵向悬浮液态玻璃胶囊槽 + 弹簧滑动高亮玻璃透镜（支持点击与纵向拖动切换）；
/// - 按压滑块时框内透明高光、框外轻微压暗形成清晰对比。
class LiquidGlassNavigationRail extends StatefulWidget {
  const LiquidGlassNavigationRail({
    super.key,
    required this.selectedIndex,
    required this.destinations,
    required this.onDestinationSelected,
    this.leading,
    this.searchAction,
    this.hideLabel = false,
    this.width = 64.0,
  }) : assert(destinations.length >= 2);

  final int selectedIndex;
  final List<LiquidGlassNavDestination> destinations;
  final ValueChanged<int> onDestinationSelected;
  final Widget? leading;
  final Widget? searchAction;
  final bool hideLabel;
  final double width;

  @override
  State<LiquidGlassNavigationRail> createState() =>
      _LiquidGlassNavigationRailState();
}

class _LiquidGlassNavigationRailState extends State<LiquidGlassNavigationRail>
    with TickerProviderStateMixin {
  late final AnimationController _lensIndexController;
  late final AnimationController _pressScaleController;
  late final AnimationController _pressGlowController;

  bool _isDragging = false;
  bool _isPressed = false;
  int _hoveredIndex = 0;
  Alignment _touchAlignment = Alignment.center;
  double _lastLensValue = 0.0;
  double _stretchAmount = 0.0;

  static const double _kDockInset = 4.0;
  static const double _kSlotHeight = 62.0;

  @override
  void initState() {
    super.initState();
    _hoveredIndex = widget.selectedIndex;
    _lastLensValue = widget.selectedIndex.toDouble();
    _lensIndexController = AnimationController.unbounded(
      vsync: this,
      value: widget.selectedIndex.toDouble(),
    )..addListener(_onLensTick);
    _pressScaleController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
    _pressGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 280),
    );
  }

  @override
  void didUpdateWidget(LiquidGlassNavigationRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex && !_isDragging) {
      _hoveredIndex = widget.selectedIndex;
      _animateLensTo(widget.selectedIndex.toDouble());
    }
  }

  @override
  void dispose() {
    _lensIndexController
      ..removeListener(_onLensTick)
      ..dispose();
    _pressScaleController.dispose();
    _pressGlowController.dispose();
    super.dispose();
  }

  void _onLensTick() {
    final double current = _lensIndexController.value;
    final double delta = (current - _lastLensValue).abs();
    _lastLensValue = current;
    final double nextStretch = (delta * 2.4).clamp(0.0, 0.16);
    _stretchAmount = _stretchAmount * 0.65 + nextStretch * 0.35;
  }

  void _animateLensTo(double target) {
    final simulation = SpringSimulation(
      kLiquidGlassSlideSpring,
      _lensIndexController.value,
      target,
      _lensIndexController.velocity,
    );
    _lensIndexController.animateWith(simulation);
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

  double _localYToIndex(double localDy, double dockHeight) {
    final double innerHeight = math.max(1.0, dockHeight - _kDockInset * 2);
    final double slotHeight = innerHeight / widget.destinations.length;
    final double raw = (localDy - _kDockInset) / slotHeight - 0.5;
    return raw.clamp(0.0, (widget.destinations.length - 1).toDouble());
  }

  void _updateTouchAlignment(Offset localPos, double dockHeight) {
    final double nx = ((localPos.dx / math.max(1.0, widget.width)) * 2.0 - 1.0)
        .clamp(-1.0, 1.0);
    final double ny = ((localPos.dy / math.max(1.0, dockHeight)) * 2.0 - 1.0)
        .clamp(-1.0, 1.0);
    _touchAlignment = Alignment(nx, ny);
  }

  void _handlePointerDown(PointerDownEvent event, double dockHeight) {
    _isPressed = true;
    _isDragging = false;
    _updateTouchAlignment(event.localPosition, dockHeight);
    _animateOuterScale(1.025);
    _pressGlowController.forward();

    final int tappedIndex = _localYToIndex(
      event.localPosition.dy,
      dockHeight,
    ).round();
    _hoveredIndex = tappedIndex;
    if (tappedIndex != widget.selectedIndex) {
      _animateLensTo(tappedIndex.toDouble());
    }
    setState(() {});
  }

  void _handlePointerMove(PointerMoveEvent event, double dockHeight) {
    if (!_isPressed) return;
    _updateTouchAlignment(event.localPosition, dockHeight);
    final double continuousIndex = _localYToIndex(
      event.localPosition.dy,
      dockHeight,
    );
    final int nextHover = continuousIndex.round();
    if (!_isDragging && event.delta.dy.abs() > 1.5) {
      _isDragging = true;
    }
    if (_isDragging) {
      _lensIndexController.value = continuousIndex;
      if (nextHover != _hoveredIndex) {
        _hoveredIndex = nextHover;
        liquidGlassHaptic();
      }
    }
  }

  void _handlePointerUp(PointerUpEvent event, double dockHeight) {
    if (!_isPressed) return;
    final int targetIndex = _localYToIndex(
      event.localPosition.dy,
      dockHeight,
    ).round();
    _isPressed = false;
    _isDragging = false;
    _hoveredIndex = targetIndex;
    _animateOuterScale(1.0);
    _pressGlowController.reverse();
    _animateLensTo(targetIndex.toDouble());
    liquidGlassHaptic();
    widget.onDestinationSelected(targetIndex);
    setState(() {});
  }

  void _handlePointerCancel() {
    if (!_isPressed) return;
    _isPressed = false;
    _isDragging = false;
    _hoveredIndex = widget.selectedIndex;
    _animateOuterScale(1.0);
    _pressGlowController.reverse();
    _animateLensTo(widget.selectedIndex.toDouble());
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets viewPadding = MediaQuery.viewPaddingOf(context);
    final ColorScheme colorScheme = ColorScheme.of(context);
    final bool isDark = colorScheme.brightness == Brightness.dark;
    final double dockHeight =
        widget.destinations.length * _kSlotHeight + _kDockInset * 2;
    final double innerHeight = dockHeight - _kDockInset * 2;
    final double slotHeight = innerHeight / widget.destinations.length;
    final double lensWidth = widget.width - _kDockInset * 2;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        viewPadding.left + 12.0,
        viewPadding.top + 14.0,
        8.0,
        viewPadding.bottom + 14.0,
      ),
      child: SizedBox(
        width: widget.width,
        child: Column(
          children: [
            if (widget.leading != null) widget.leading!,
            if (widget.searchAction != null) ...[
              const SizedBox(height: 12.0),
              widget.searchAction!,
            ],
            const Spacer(),
            Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) => _handlePointerDown(e, dockHeight),
              onPointerMove: (e) => _handlePointerMove(e, dockHeight),
              onPointerUp: (e) => _handlePointerUp(e, dockHeight),
              onPointerCancel: (_) => _handlePointerCancel(),
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _lensIndexController,
                  _pressScaleController,
                  _pressGlowController,
                ]),
                builder: (context, _) {
                  final double press = _pressGlowController.value;
                  final double lensPos = _lensIndexController.value.clamp(
                    0.0,
                    (widget.destinations.length - 1).toDouble(),
                  );
                  final double lensTop = lensPos * slotHeight;
                  final double stretchY = 1.0 + _stretchAmount + 0.07 * press;
                  final double stretchX =
                      1.0 - _stretchAmount * 0.25 + 0.05 * press;

                  return Transform.scale(
                    scale: _pressScaleController.value,
                    child: LiquidGlassSurface(
                      width: widget.width,
                      height: dockHeight,
                      borderRadius: BorderRadius.all(
                        Radius.circular(widget.width / 2),
                      ),
                      pressProgress: press,
                      touchAlignment: _touchAlignment,
                      padding: const EdgeInsets.all(_kDockInset),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.topCenter,
                        children: [
                          Positioned(
                            top: lensTop,
                            width: lensWidth,
                            height: slotHeight,
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.diagonal3Values(
                                stretchX,
                                stretchY,
                                1.0,
                              ),
                              child: _LiquidGlassDockLens(
                                height: lensWidth,
                                isDark: isDark,
                                pressProgress: press,
                                primaryColor: colorScheme.primary,
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (
                                int i = 0;
                                i < widget.destinations.length;
                                i++
                              )
                                Expanded(
                                  child: _buildRailItem(
                                    index: i,
                                    destination: widget.destinations[i],
                                    lensPos: lensPos,
                                    press: press,
                                    colorScheme: colorScheme,
                                    isDark: isDark,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }

  Widget _buildRailItem({
    required int index,
    required LiquidGlassNavDestination destination,
    required double lensPos,
    required double press,
    required ColorScheme colorScheme,
    required bool isDark,
  }) {
    final double proximity = (1.0 - (lensPos - index).abs()).clamp(0.0, 1.0);
    final bool isSelected = proximity > 0.5;
    final Color unselectedFg = isDark
        ? Colors.white.withValues(alpha: 0.92)
        : Colors.black.withValues(alpha: 0.86);
    final Color selectedFg = isDark
        ? Color.lerp(colorScheme.primary, Colors.white, 0.32)!
        : colorScheme.primary;
    final Color fgColor = Color.lerp(unselectedFg, selectedFg, proximity)!;
    final List<Shadow> shadows = LiquidGlassContrast.foregroundShadows(isDark);
    final double itemScale = 1.0 + 0.05 * proximity + 0.11 * proximity * press;

    return Transform.scale(
      scale: itemScale,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconTheme.merge(
            data: IconThemeData(
              size: widget.hideLabel ? 24.0 : 22.0,
              color: fgColor,
              shadows: shadows,
            ),
            child: isSelected
                ? (destination.selectedIcon ?? destination.icon)
                : destination.icon,
          ),
          if (!widget.hideLabel) ...[
            const SizedBox(height: 2.0),
            Text(
              destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.1,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: fgColor,
                shadows: shadows,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
