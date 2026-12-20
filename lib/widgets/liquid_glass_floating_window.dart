import 'dart:math' as math;

import 'package:flutter/material.dart';

enum LiquidGlassDockSide { none, left, right }

/// Translucent Liquid Glass panel theme for floating or side-docked overlays.
ThemeData buildLiquidGlassPanelTheme(ThemeData base) {
  final ColorScheme cs = base.colorScheme;
  final bool isDark = cs.brightness == Brightness.dark;
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: Colors.transparent,
    cardColor: cs.surface.withValues(alpha: isDark ? 0.30 : 0.42),
    cardTheme: base.cardTheme.copyWith(
      color: cs.surface.withValues(alpha: isDark ? 0.30 : 0.42),
      surfaceTintColor: Colors.transparent,
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
    ),
    colorScheme: cs.copyWith(
      surface: Colors.transparent,
      surfaceContainerLowest: Colors.transparent,
      surfaceContainerLow: cs.surfaceContainerLow.withValues(
        alpha: isDark ? 0.28 : 0.40,
      ),
      surfaceContainer: cs.surfaceContainer.withValues(
        alpha: isDark ? 0.34 : 0.46,
      ),
      surfaceContainerHigh: cs.surfaceContainerHigh.withValues(
        alpha: isDark ? 0.40 : 0.52,
      ),
    ),
  );
}

/// Draggable, resizable, and left/right edge-dockable Liquid Glass window
/// used in Desktop Theater Mode (zero BackdropFilter readback over video).
class LiquidGlassFloatingWindow extends StatefulWidget {
  const LiquidGlassFloatingWindow({
    super.key,
    required this.title,
    required this.icon,
    required this.rect,
    required this.viewportSize,
    required this.onRectChanged,
    required this.onDockSideChanged,
    required this.onClose,
    required this.child,
    this.minSize = const Size(260, 220),
    this.onSnapPreviewChanged,
    this.onFocus,
  });

  final String title;
  final IconData icon;
  final Rect rect;
  final Size viewportSize;
  final ValueChanged<Rect> onRectChanged;
  final ValueChanged<LiquidGlassDockSide> onDockSideChanged;
  final VoidCallback onClose;
  final Widget child;
  final Size minSize;
  final ValueChanged<LiquidGlassDockSide>? onSnapPreviewChanged;
  final VoidCallback? onFocus;

  @override
  State<LiquidGlassFloatingWindow> createState() =>
      _LiquidGlassFloatingWindowState();
}

class _LiquidGlassFloatingWindowState extends State<LiquidGlassFloatingWindow> {
  static const double _snapThreshold = 42.0;

  Offset _dragStartGlobal = Offset.zero;
  Rect _dragStartRect = Rect.zero;
  LiquidGlassDockSide _previewSide = LiquidGlassDockSide.none;

  Rect _clampRect(Rect r) {
    final double maxW = math.max(widget.minSize.width, widget.viewportSize.width - 24);
    final double maxH = math.max(widget.minSize.height, widget.viewportSize.height - 24);
    final double w = r.width.clamp(widget.minSize.width, maxW);
    final double h = r.height.clamp(widget.minSize.height, maxH);
    final double left = r.left.clamp(12.0, math.max(12.0, widget.viewportSize.width - w - 12));
    final double top = r.top.clamp(12.0, math.max(12.0, widget.viewportSize.height - h - 12));
    return Rect.fromLTWH(left, top, w, h);
  }

  void _updateSnapPreview(LiquidGlassDockSide side) {
    if (_previewSide == side) return;
    _previewSide = side;
    widget.onSnapPreviewChanged?.call(side);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final bool isDark = cs.brightness == Brightness.dark;
    final Rect r = _clampRect(widget.rect);

    return Positioned(
      left: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => widget.onFocus?.call(),
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(22)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.16),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(22)),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(Radius.circular(22)),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [
                            cs.surfaceContainerHigh.withValues(alpha: 0.92),
                            cs.surface.withValues(alpha: 0.90),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.95),
                            cs.surfaceContainerLow.withValues(alpha: 0.92),
                          ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: isDark ? 0.26 : 0.88),
                    width: 1.2,
                  ),
                ),
                child: Stack(
                  children: [
                    Column(
                      children: [
                        MouseRegion(
                          cursor: SystemMouseCursors.grab,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: (details) {
                              _dragStartGlobal = details.globalPosition;
                              _dragStartRect = r;
                              widget.onFocus?.call();
                            },
                            onPanUpdate: (details) {
                              final Offset delta =
                                  details.globalPosition - _dragStartGlobal;
                              final Rect next = _clampRect(
                                _dragStartRect.shift(delta),
                              );
                              widget.onRectChanged(next);
                              if (next.left <= _snapThreshold) {
                                _updateSnapPreview(LiquidGlassDockSide.left);
                              } else if (next.right >=
                                  widget.viewportSize.width - _snapThreshold) {
                                _updateSnapPreview(LiquidGlassDockSide.right);
                              } else {
                                _updateSnapPreview(LiquidGlassDockSide.none);
                              }
                            },
                            onPanEnd: (_) {
                              final LiquidGlassDockSide target = _previewSide;
                              _updateSnapPreview(LiquidGlassDockSide.none);
                              if (target != LiquidGlassDockSide.none) {
                                widget.onDockSideChanged(target);
                              }
                            },
                            onPanCancel: () =>
                                _updateSnapPreview(LiquidGlassDockSide.none),
                            child: SizedBox(
                              height: 46,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  left: 14,
                                  right: 6,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      widget.icon,
                                      size: 18,
                                      color: cs.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        widget.title,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Dock left',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.dock_rounded,
                                        size: 17,
                                      ),
                                      onPressed: () => widget.onDockSideChanged(
                                        LiquidGlassDockSide.left,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Dock right',
                                      visualDensity: VisualDensity.compact,
                                      icon: Transform.flip(
                                        flipX: true,
                                        child: const Icon(
                                          Icons.dock_rounded,
                                          size: 17,
                                        ),
                                      ),
                                      onPressed: () => widget.onDockSideChanged(
                                        LiquidGlassDockSide.right,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Close',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 19,
                                      ),
                                      onPressed: widget.onClose,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: Colors.white.withValues(
                            alpha: isDark ? 0.14 : 0.35,
                          ),
                        ),
                        Expanded(
                          child: Theme(
                            data: buildLiquidGlassPanelTheme(theme),
                            child: widget.child,
                          ),
                        ),
                      ],
                    ),
                    // Bottom-right resize grip
                    Positioned(
                      right: 0,
                      bottom: 0,
                      width: 24,
                      height: 24,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.resizeUpLeftDownRight,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (details) {
                            _dragStartGlobal = details.globalPosition;
                            _dragStartRect = r;
                          },
                          onPanUpdate: (details) {
                            final Offset delta =
                                details.globalPosition - _dragStartGlobal;
                            widget.onRectChanged(
                              _clampRect(
                                Rect.fromLTWH(
                                  _dragStartRect.left,
                                  _dragStartRect.top,
                                  _dragStartRect.width + delta.dx,
                                  _dragStartRect.height + delta.dy,
                                ),
                              ),
                            );
                          },
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                Icons.drag_handle_rounded,
                                size: 12,
                                color: cs.onSurface.withValues(alpha: 0.36),
                              ),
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
      ),
    );
  }
}

/// Side-docked Theater glass panel with drag-to-resize inner edge.
class LiquidGlassDockedPanel extends StatelessWidget {
  const LiquidGlassDockedPanel({
    super.key,
    required this.title,
    required this.icon,
    required this.side,
    required this.width,
    required this.onWidthChanged,
    required this.onUndock,
    required this.onClose,
    required this.child,
    this.minWidth = 240,
    this.maxWidth = 420,
  });

  final String title;
  final IconData icon;
  final LiquidGlassDockSide side;
  final double width;
  final ValueChanged<double> onWidthChanged;
  final VoidCallback onUndock;
  final VoidCallback onClose;
  final Widget child;
  final double minWidth;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final bool isDark = cs.brightness == Brightness.dark;
    final bool isLeft = side == LiquidGlassDockSide.left;

    return Positioned(
      left: isLeft ? 0 : null,
      right: isLeft ? null : 0,
      top: 0,
      bottom: 0,
      width: width.clamp(minWidth, maxWidth),
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [
                      cs.surfaceContainerHigh.withValues(alpha: 0.92),
                      cs.surface.withValues(alpha: 0.90),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.95),
                      cs.surfaceContainerLow.withValues(alpha: 0.92),
                    ],
            ),
            border: Border(
              right: isLeft
                  ? BorderSide(
                      color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.65),
                    )
                  : BorderSide.none,
              left: !isLeft
                  ? BorderSide(
                      color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.65),
                    )
                  : BorderSide.none,
            ),
          ),
          child: Stack(
            children: [
              Column(
                children: [
                  SizedBox(
                    height: 46,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 14, right: 6),
                      child: Row(
                        children: [
                          Icon(icon, size: 18, color: cs.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Pop out to floating window',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 17,
                            ),
                            onPressed: onUndock,
                          ),
                          IconButton(
                            tooltip: 'Close',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close_rounded, size: 19),
                            onPressed: onClose,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.35),
                  ),
                  Expanded(
                    child: Theme(
                      data: buildLiquidGlassPanelTheme(theme),
                      child: child,
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: isLeft ? 0 : null,
                left: isLeft ? null : 0,
                width: 10,
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeLeftRight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onPanUpdate: (details) {
                      final double next =
                          width + (isLeft ? details.delta.dx : -details.delta.dx);
                      onWidthChanged(next.clamp(minWidth, maxWidth));
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
