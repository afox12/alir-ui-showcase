import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:alir_ui_showcase/widgets/liquid_glass.dart';
import 'package:flutter/material.dart';

const List<Shadow> kPlayerGlassShadows = [
  Shadow(color: Color(0x99000000), blurRadius: 0.0, offset: Offset(0, 0.75)),
];

// RepaintBoundary retains drawing commands, but the GPU still has to replay
// the gradients over the moving video. Cache only the glass, never its child.
class _GlassBackground extends Decoration {
  const _GlassBackground({
    required this.borderRadius,
    required this.config,
    required this.baseAlpha,
    this.isCircle = false,
  });

  final double borderRadius;
  final LiquidGlassConfig config;
  final double baseAlpha;
  final bool isCircle;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _GlassPainter(this);

  @override
  bool operator ==(Object other) =>
      other is _GlassBackground &&
      other.borderRadius == borderRadius &&
      other.config == config &&
      other.baseAlpha == baseAlpha &&
      other.isCircle == isCircle;

  @override
  int get hashCode => Object.hash(borderRadius, config, baseAlpha, isCircle);

  void draw(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final double r = isCircle
        ? math.min(size.width, size.height) * 0.5
        : math.min(borderRadius, math.min(size.width, size.height) * 0.5);
    final RRect rrect = RRect.fromRectAndRadius(rect, Radius.circular(r));

    final double frostBoost = (config.frost / 24.0).clamp(0.0, 1.0) * 0.22;
    final double tintBoost = config.tintAmount.clamp(0.0, 1.0) * 0.28;
    final double effectiveAlpha = (baseAlpha + frostBoost + tintBoost).clamp(
      0.24,
      0.78,
    );

    // 1. Crisp zero-blur outer dark contour (avoids offscreen MaskFilter.blur
    //    passes on Impeller so 4K60 playback never stalls).
    final Paint contourPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = Colors.black.withValues(alpha: 0.24);
    canvas.drawRRect(rrect.inflate(0.6), contourPaint);

    // 2. Translucent glass body with gentle top-to-bottom optical falloff.
    final Paint bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.fromRGBO(28, 32, 40, (effectiveAlpha * 0.90).clamp(0.0, 1.0)),
          Color.fromRGBO(12, 15, 20, effectiveAlpha),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, bodyPaint);

    // 3. Top inner specular sheen arc (simulates light catching upper glass lip).
    final double highlight = config.highlight.clamp(0.0, 1.0);
    if (highlight > 0.02) {
      final Rect innerRect = rect.deflate(0.8);
      final RRect innerRRect = RRect.fromRectAndRadius(
        innerRect,
        Radius.circular(math.max(0.0, r - 0.8)),
      );
      final Paint sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.42, 1.0],
          colors: [
            Colors.white.withValues(alpha: 0.16 * highlight),
            Colors.white.withValues(alpha: 0.02 * highlight),
            Colors.transparent,
          ],
        ).createShader(innerRect);
      canvas.drawRRect(innerRRect, sheenPaint);
    }

    // 4. Prismatic chromatic dispersion rim (subtle cyan/violet optical edge).
    final double dispersion = config.dispersion.clamp(0.0, 1.0);
    final double strokeWidth = (0.85 + (config.refractionHeight / 40.0) * 0.75)
        .clamp(0.85, 1.65);
    final RRect rimRRect = rrect.deflate(strokeWidth * 0.5);
    if (dispersion > 0.04) {
      final Paint dispersionPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 0.4
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.35, 0.7, 1.0],
          colors: [
            Color.fromRGBO(140, 225, 255, 0.28 * dispersion * highlight),
            Color.fromRGBO(255, 255, 255, 0.10 * dispersion * highlight),
            Color.fromRGBO(255, 175, 235, 0.24 * dispersion * highlight),
            Color.fromRGBO(170, 210, 255, 0.18 * dispersion * highlight),
          ],
        ).createShader(rect);
      canvas.drawRRect(rimRRect, dispersionPaint);
    }

    // 5. Crisp Fresnel specular highlight border (brightest top-left & bottom-right).
    final Paint rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.35, 0.68, 1.0],
        colors: [
          Colors.white.withValues(alpha: (0.64 * highlight).clamp(0.12, 0.78)),
          Colors.white.withValues(alpha: (0.16 * highlight).clamp(0.06, 0.28)),
          Colors.white.withValues(alpha: (0.12 * highlight).clamp(0.05, 0.22)),
          Colors.white.withValues(alpha: (0.44 * highlight).clamp(0.10, 0.56)),
        ],
      ).createShader(rect);
    canvas.drawRRect(rimRRect, rimPaint);
  }
}

class _GlassPainter extends BoxPainter {
  _GlassPainter(this.background);

  final _GlassBackground background;
  ui.Image? _image;
  Size? _size;
  double? _scale;
  static const _padding = 2.0; // Includes the outer stroke.

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    if (size.isEmpty) return;
    final scale = configuration.devicePixelRatio ?? 1;
    if (_image == null || size != _size || scale != _scale) {
      final recorder = ui.PictureRecorder();
      final local = Canvas(recorder)
        ..scale(scale)
        ..translate(_padding, _padding);
      background.draw(local, size);
      final picture = recorder.endRecording();
      try {
        final image = picture.toImageSync(
          ((size.width + 2 * _padding) * scale).ceil(),
          ((size.height + 2 * _padding) * scale).ceil(),
        );
        _image?.dispose();
        _image = image;
        _size = size;
        _scale = scale;
      } finally {
        picture.dispose();
      }
    }
    final image = _image!;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      (offset - const Offset(_padding, _padding)) &
          Size(image.width / scale, image.height / scale),
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }
}

/// Floating Liquid Glass pill tailored for fullscreen video player controls.
/// Zero GPU backdrop readback so 4K/60fps playback stays silky smooth & cool.
class LiquidGlassPlayerPill extends StatelessWidget {
  const LiquidGlassPlayerPill({
    super.key,
    required this.child,
    this.height = 40.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 6.0),
    this.blurSigma,
  });

  final Widget child;
  final double height;
  final EdgeInsetsGeometry padding;
  final double? blurSigma;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<LiquidGlassConfig>(
        valueListenable: playerLiquidGlassConfig,
        builder: (context, cfg, builtChild) {
          return DecoratedBox(
            decoration: _GlassBackground(
              borderRadius: height * 0.5,
              config: cfg,
              baseAlpha: 0.36,
            ),
            child: builtChild,
          );
        },
        child: SizedBox(
          height: height,
          child: Padding(
            padding: padding,
            child: IconTheme.merge(
              data: const IconThemeData(
                color: Colors.white,
                shadows: kPlayerGlassShadows,
              ),
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                  color: Colors.white,
                  shadows: kPlayerGlassShadows,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ultra-slim, zero-GPU-readback translucent glass pill for small-screen 16:9
/// portrait player controls. Matches the fullscreen floating capsule language
/// without crowding the compact viewport or heating up the GPU.
class LiquidGlassMicroPill extends StatelessWidget {
  const LiquidGlassMicroPill({
    super.key,
    required this.child,
    this.height = 30.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 4.0),
  });

  final Widget child;
  final double height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.all(Radius.circular(height * 0.5));
    return RepaintBoundary(
      child: Container(
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0x5A1C2028),
              Color(0x6E101318),
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.24),
            width: 0.75,
          ),
        ),
        child: IconTheme.merge(
          data: const IconThemeData(
            color: Colors.white,
            shadows: kPlayerGlassShadows,
          ),
          child: DefaultTextStyle.merge(
            style: const TextStyle(
              color: Colors.white,
              shadows: kPlayerGlassShadows,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Circular Liquid Glass floating button for fullscreen side controls
/// (e.g. Lock Screen and Screenshot). Zero GPU readback for 60/120fps playback.
class LiquidGlassPlayerCircleButton extends StatelessWidget {
  const LiquidGlassPlayerCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.onLongPress,
    this.tooltip,
    this.size = 44.0,
  });

  final Widget icon;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget button = RepaintBoundary(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          liquidGlassHaptic();
          onTap();
        },
        onLongPress: onLongPress,
        child: ValueListenableBuilder<LiquidGlassConfig>(
          valueListenable: playerLiquidGlassConfig,
          builder: (context, cfg, builtChild) {
            return DecoratedBox(
              decoration: _GlassBackground(
                borderRadius: size * 0.5,
                config: cfg,
                baseAlpha: 0.38,
                isCircle: true,
              ),
              child: builtChild,
            );
          },
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: IconTheme.merge(
                data: const IconThemeData(
                  color: Colors.white,
                  shadows: kPlayerGlassShadows,
                ),
                child: icon,
              ),
            ),
          ),
        ),
      ),
    );
    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Option descriptor for [LiquidGlassAnchoredMenuButton].
class LiquidGlassMenuOption<T> {
  const LiquidGlassMenuOption({
    required this.value,
    required this.label,
    this.enabled = true,
    this.semanticsLabel,
  });

  final T value;
  final String label;
  final bool enabled;
  final String? semanticsLabel;
}

/// Compact Liquid Glass popover menu anchored directly ABOVE its trigger button
/// in the landscape fullscreen player (replacing the tall opaque black menu).
class LiquidGlassAnchoredMenuButton<T> extends StatelessWidget {
  const LiquidGlassAnchoredMenuButton({
    super.key,
    required this.initialValue,
    required this.itemsBuilder,
    required this.onSelected,
    required this.child,
    this.tooltip,
    this.onOpened,
    this.onClosed,
  });

  final T? initialValue;
  final List<LiquidGlassMenuOption<T>> Function(BuildContext context)
  itemsBuilder;
  final ValueChanged<T> onSelected;
  final Widget child;
  final String? tooltip;
  final VoidCallback? onOpened;
  final VoidCallback? onClosed;

  Future<void> _openPopover(BuildContext context) async {
    final RenderBox? buttonBox = context.findRenderObject() as RenderBox?;
    if (buttonBox == null || !buttonBox.hasSize) return;
    final Offset buttonTopLeft = buttonBox.localToGlobal(Offset.zero);
    final Size buttonSize = buttonBox.size;
    final Rect anchorRect = buttonTopLeft & buttonSize;
    final List<LiquidGlassMenuOption<T>> items = itemsBuilder(context);
    if (items.isEmpty) return;

    liquidGlassHaptic();
    onOpened?.call();

    final T? picked = await showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: tooltip ?? '关闭菜单',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return _AnchoredLiquidGlassPopover<T>(
          anchorRect: anchorRect,
          initialValue: initialValue,
          items: items,
        );
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final CurvedAnimation curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutQuart,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curve,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.90, end: 1.0).animate(curve),
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        );
      },
    );

    onClosed?.call();
    if (picked != null) {
      liquidGlassHaptic();
      onSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget trigger = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openPopover(context),
      child: child,
    );
    if (tooltip != null) {
      trigger = Tooltip(message: tooltip!, child: trigger);
    }
    return trigger;
  }
}

class _AnchoredLiquidGlassPopover<T> extends StatelessWidget {
  const _AnchoredLiquidGlassPopover({
    required this.anchorRect,
    required this.initialValue,
    required this.items,
  });

  final Rect anchorRect;
  final T? initialValue;
  final List<LiquidGlassMenuOption<T>> items;

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    final EdgeInsets safe = MediaQuery.viewPaddingOf(context);
    final ColorScheme cs = ColorScheme.of(context);

    // Compact popover sizing based on item count & label length.
    final int maxChars = items.fold<int>(
      4,
      (prev, e) => math.max(prev, e.label.length),
    );
    final double menuWidth = (maxChars * 14.0 + 44.0).clamp(112.0, 196.0);
    const double itemHeight = 36.0;
    const double verticalPad = 12.0;
    final double desiredHeight = items.length * itemHeight + verticalPad;
    final double spaceAbove = math.max(0.0, anchorRect.top - safe.top - 18.0);
    final double spaceBelow = math.max(
      0.0,
      screen.height - anchorRect.bottom - safe.bottom - 18.0,
    );
    final bool openBelow =
        anchorRect.center.dy < screen.height * 0.5 ||
        (spaceAbove < math.min(desiredHeight, 180.0) &&
            spaceBelow > spaceAbove);
    final double availableSpace = openBelow ? spaceBelow : spaceAbove;
    final double maxAllowedHeight = math.min(
      screen.height * 0.56,
      math.max(120.0, availableSpace),
    );
    final double menuHeight = math.min(desiredHeight, maxAllowedHeight);

    // Horizontally centered to the trigger button, clamped inside safe edges.
    final double minLeft = safe.left + 12.0;
    final double maxLeft = math.max(
      minLeft,
      screen.width - safe.right - menuWidth - 12.0,
    );
    final double left = (anchorRect.center.dx - menuWidth / 2).clamp(
      minLeft,
      maxLeft,
    );
    final double? top = openBelow
        ? (anchorRect.bottom + 8.0).clamp(
            safe.top + 8.0,
            math.max(safe.top + 8.0, screen.height - safe.bottom - menuHeight - 8.0),
          )
        : null;
    final double? bottom = openBelow
        ? null
        : (screen.height - anchorRect.top + 10.0).clamp(
            safe.bottom + 12.0,
            math.max(safe.bottom + 12.0, screen.height - safe.top - menuHeight - 8.0),
          );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
          Positioned(
            left: left,
            top: top,
            bottom: bottom,
            width: menuWidth,
            height: menuHeight,
            child: RepaintBoundary(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(Radius.circular(18.0)),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xE6242A34),
                      Color(0xF0151820),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                    width: 0.9,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x4D000000),
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6.0,
                    vertical: 6.0,
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final item in items)
                          _PopoverOptionRow<T>(
                            item: item,
                            selected: item.value == initialValue,
                            primaryColor: cs.primary,
                            onTap: () => Navigator.of(context).pop(item.value),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PopoverOptionRow<T> extends StatelessWidget {
  const _PopoverOptionRow({
    required this.item,
    required this.selected,
    required this.primaryColor,
    required this.onTap,
  });

  final LiquidGlassMenuOption<T> item;
  final bool selected;
  final Color primaryColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color textColor = !item.enabled
        ? const Color(0x66FFFFFF)
        : Colors.white;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: item.enabled ? onTap : null,
      child: Container(
        height: 36.0,
        padding: const EdgeInsets.symmetric(horizontal: 12.0),
        decoration: selected
            ? BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.circular(12.0)),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    primaryColor.withValues(alpha: 0.88),
                    Color.lerp(primaryColor, Colors.white, 0.18)!.withValues(
                      alpha: 0.78,
                    ),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.55),
                  width: 0.9,
                ),
              )
            : null,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                semanticsLabel: item.semanticsLabel,
                style: TextStyle(
                  color: textColor,
                  fontSize: 13.0,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  shadows: kPlayerGlassShadows,
                ),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 5.0),
              const Icon(
                Icons.check_rounded,
                size: 14.0,
                color: Colors.white,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Floating translucent Liquid Glass modal card for video player bottom sheets
/// (更多 / 弹幕设置 / 分享 / 下载 / 评论操作).
class LiquidGlassSheetCard extends StatelessWidget {
  const LiquidGlassSheetCard({
    super.key,
    required this.child,
    this.borderRadius = 22.0,
    this.margin = const EdgeInsets.fromLTRB(10, 8, 10, 10),
    this.showHandle = true,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry margin;
  final bool showHandle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.all(Radius.circular(borderRadius));
    final List<Color> gradientColors = isDark
        ? [
            theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.62),
            const Color(0xBA141820),
          ]
        : [
            Colors.white.withValues(alpha: 0.72),
            theme.colorScheme.surface.withValues(alpha: 0.58),
          ];
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.24)
        : Colors.white.withValues(alpha: 0.85);
    final handleColor = theme.colorScheme.onSurface.withValues(alpha: 0.28);

    return RepaintBoundary(
      child: Padding(
        padding: margin,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.16),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Material(
                type: MaterialType.transparency,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: gradientColors,
                    ),
                    borderRadius: radius,
                    border: Border.all(color: borderColor, width: 1.1),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (showHandle)
                        Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 4),
                          child: Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color: handleColor,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      Flexible(child: child),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LiquidGlassSheetAction {
  const LiquidGlassSheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? subtitle;
}

/// Compact 3-column translucent quick-action grid used inside player sheets.
class LiquidGlassQuickActionGrid extends StatelessWidget {
  const LiquidGlassQuickActionGrid({
    super.key,
    required this.actions,
    this.columns = 3,
    this.padding = const EdgeInsets.fromLTRB(14, 8, 14, 10),
  });

  final List<LiquidGlassSheetAction> actions;
  final int columns;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tileBg = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.65);
    final tileBorder = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.45);
    final badgeBg = theme.colorScheme.primary.withValues(
      alpha: isDark ? 0.22 : 0.12,
    );

    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < actions.length; i += columns) {
      final chunk = actions.sublist(
        i,
        math.min(i + columns, actions.length),
      );
      rows.add(
        Row(
          spacing: 8,
          children: [
            for (final action in chunk)
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: action.onTap,
                    borderRadius: const BorderRadius.all(Radius.circular(14)),
                    child: Ink(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: tileBg,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(14),
                        ),
                        border: Border.all(color: tileBorder, width: 0.7),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: badgeBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              action.icon,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            action.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          if (action.subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              action.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            for (int pad = chunk.length; pad < columns; pad++)
              const Expanded(child: SizedBox.shrink()),
          ],
        ),
      );
    }

    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: rows,
      ),
    );
  }
}

/// Grouped rounded translucent card section for structured settings inside
/// [LiquidGlassSheetCard] (e.g. player "更多" sheet).
class LiquidGlassSettingsGroup extends StatelessWidget {
  const LiquidGlassSettingsGroup({
    super.key,
    this.title,
    required this.children,
    this.margin = const EdgeInsets.fromLTRB(14, 6, 14, 8),
  });

  final String? title;
  final List<Widget> children;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.58);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.45);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.35);

    return Padding(
      padding: margin,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 6),
              child: Text(
                title!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(16)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: const BorderRadius.all(Radius.circular(16)),
                border: Border.all(color: borderColor, width: 0.75),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < children.length; i++) ...[
                    children[i],
                    if (i < children.length - 1)
                      Divider(
                        height: 0.6,
                        thickness: 0.6,
                        indent: 46,
                        endIndent: 12,
                        color: dividerColor,
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
