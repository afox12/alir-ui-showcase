import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Zero-GPU-backdrop-readback frosted Liquid Glass quick-launcher orb.
/// Designed to sit safely above 60fps video without triggering expensive
/// per-frame full-screen BackdropFilter readbacks.
class TheaterQuickOrbVisual extends StatelessWidget {
  const TheaterQuickOrbVisual({
    super.key,
    required this.colorScheme,
    required this.expanded,
    this.isDragging = false,
    this.size = 44.0,
  });

  final ColorScheme colorScheme;
  final bool expanded;
  final bool isDragging;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bool isDark = colorScheme.brightness == Brightness.dark;
    return AnimatedScale(
      scale: isDragging ? 1.08 : (expanded ? 1.04 : 1.0),
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    colorScheme.surfaceContainerHigh.withValues(alpha: 0.90),
                    colorScheme.surfaceContainer.withValues(alpha: 0.82),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.92),
                    colorScheme.surfaceContainerLow.withValues(alpha: 0.86),
                  ],
          ),
          border: Border.all(
            color: expanded
                ? colorScheme.primary.withValues(alpha: 0.78)
                : Colors.white.withValues(alpha: isDark ? 0.28 : 0.85),
            width: expanded ? 1.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.16),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: AnimatedRotation(
            turns: expanded ? 0.125 : 0.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: Icon(
              expanded ? Icons.add_rounded : Icons.apps_rounded,
              size: size * 0.48,
              color: expanded ? colorScheme.primary : colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// Action descriptor rendered inside [TheaterQuickOrbOverlay]'s popover menu.
class TheaterQuickAction {
  const TheaterQuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

/// Draggable floating quick-launcher orb + popover menu that can also be
/// controlled externally when docked on the left or right of a bottom quick bar.
class TheaterQuickOrbOverlay extends StatefulWidget {
  const TheaterQuickOrbOverlay({
    super.key,
    required this.actions,
    this.showFloatingOrb = true,
    this.initialNormalizedPos = const Offset(0.95, 0.80),
    this.onPositionChanged,
    this.onExpandedChanged,
  });

  final List<TheaterQuickAction> actions;
  final bool showFloatingOrb;
  final Offset initialNormalizedPos;
  final ValueChanged<Offset>? onPositionChanged;
  final ValueChanged<bool>? onExpandedChanged;

  @override
  State<TheaterQuickOrbOverlay> createState() => TheaterQuickOrbOverlayState();
}

class TheaterQuickOrbOverlayState extends State<TheaterQuickOrbOverlay> {
  static const double _orbSize = 44.0;
  static const double _edgeMargin = 14.0;

  late Offset _normPos = widget.initialNormalizedPos;
  bool _expanded = false;
  bool _dragging = false;

  void toggleMenu() {
    setState(() => _expanded = !_expanded);
    widget.onExpandedChanged?.call(_expanded);
  }

  void closeMenu() {
    if (!_expanded) return;
    setState(() => _expanded = false);
    widget.onExpandedChanged?.call(false);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool isDark = cs.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxW = constraints.maxWidth;
        final double maxH = constraints.maxHeight;
        final double usableW = math.max(1.0, maxW - _orbSize - _edgeMargin * 2);
        final double usableH = math.max(1.0, maxH - _orbSize - _edgeMargin * 2);

        final double left = _edgeMargin + _normPos.dx.clamp(0.0, 1.0) * usableW;
        final double top = _edgeMargin + _normPos.dy.clamp(0.0, 1.0) * usableH;

        const double menuW = 196.0;
        final double menuH = widget.actions.length * 44.0 + 16.0;
        final double menuLeft = widget.showFloatingOrb
            ? (left + _orbSize / 2 > maxW * 0.5
                  ? (left - menuW - 10).clamp(12.0, math.max(12.0, maxW - menuW - 12))
                  : (left + _orbSize + 10).clamp(12.0, math.max(12.0, maxW - menuW - 12)))
            : ((maxW - menuW) / 2).clamp(12.0, math.max(12.0, maxW - menuW - 12));
        final double menuTop = widget.showFloatingOrb
            ? (top + _orbSize - menuH).clamp(12.0, math.max(12.0, maxH - menuH - 12))
            : (maxH - menuH - 76.0).clamp(12.0, math.max(12.0, maxH - menuH - 12));

        return Stack(
          fit: StackFit.expand,
          children: [
            if (_expanded)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: closeMenu,
                ),
              ),
            if (_expanded)
              Positioned(
                left: menuLeft,
                top: menuTop,
                width: menuW,
                child: RepaintBoundary(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.all(Radius.circular(18)),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? [
                                cs.surfaceContainerHigh.withValues(alpha: 0.94),
                                cs.surface.withValues(alpha: 0.92),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.96),
                                cs.surfaceContainerLow.withValues(alpha: 0.94),
                              ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: isDark ? 0.22 : 0.88),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.16),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final action in widget.actions)
                            Material(
                              type: MaterialType.transparency,
                              child: InkWell(
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(12),
                                ),
                                onTap: () {
                                  closeMenu();
                                  action.onTap();
                                },
                                child: SizedBox(
                                  height: 44,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          action.icon,
                                          size: 18,
                                          color: cs.primary,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            action.label,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w500,
                                              color: cs.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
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
            if (widget.showFloatingOrb)
              Positioned(
                left: left,
                top: top,
                child: RepaintBoundary(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: toggleMenu,
                    onPanStart: (_) => setState(() => _dragging = true),
                    onPanUpdate: (details) {
                      final double nextLeft = (left + details.delta.dx).clamp(
                        _edgeMargin,
                        _edgeMargin + usableW,
                      );
                      final double nextTop = (top + details.delta.dy).clamp(
                        _edgeMargin,
                        _edgeMargin + usableH,
                      );
                      setState(() {
                        _normPos = Offset(
                          (nextLeft - _edgeMargin) / usableW,
                          (nextTop - _edgeMargin) / usableH,
                        );
                      });
                    },
                    onPanEnd: (_) {
                      setState(() => _dragging = false);
                      widget.onPositionChanged?.call(_normPos);
                    },
                    onPanCancel: () {
                      setState(() => _dragging = false);
                      widget.onPositionChanged?.call(_normPos);
                    },
                    child: TheaterQuickOrbVisual(
                      colorScheme: cs,
                      expanded: _expanded,
                      isDragging: _dragging,
                      size: _orbSize,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
