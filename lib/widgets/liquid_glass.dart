import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart' as lgr;
import 'package:flutter/material.dart';

/// Live tunable optical parameters mapped directly to `liquid_glass_renderer`'s
/// [lgr.LiquidGlassSettings] & [lgr.LiquidGlassAppearance].
@immutable
class LiquidGlassConfig {
  const LiquidGlassConfig({
    this.frost = 0.0,
    this.refractionHeight = 10.0,
    this.refractionAmount = 10.0,
    this.dispersion = 0.25,
    this.highlight = 0.72,
    this.tintAmount = 0.0,
    this.clearMaterial = true,
  });

  /// Default crisp iOS 27 Clear preset (frost 0, refraction 10, height 10,
  /// dispersion 25%, highlight 72%, tint 0%).
  static const LiquidGlassConfig defaults = LiquidGlassConfig();

  /// Frosted iOS 27 Regular preset.
  static const LiquidGlassConfig ios27Regular = LiquidGlassConfig(
    frost: 4.5,
    refractionHeight: 16.0,
    refractionAmount: 24.0,
    dispersion: 0.15,
    highlight: 0.60,
    tintAmount: 0.25,
    clearMaterial: false,
  );

  /// Backdrop blur in logical pixels (`0.0` - `24.0`).
  final double frost;

  /// Bevel height in logical pixels (`4.0` - `40.0`).
  final double refractionHeight;

  /// Refraction displacement amount (`0.0` - `120.0`).
  final double refractionAmount;

  /// Chromatic RGB dispersion (`0.0` - `1.0`).
  final double dispersion;

  /// Specular rim glint intensity (`0.0` - `1.5`).
  final double highlight;

  /// Tint mix amount (`0.0` - `1.0`).
  final double tintAmount;

  /// Whether to use `ios27Clear` color model vs `ios27Regular`.
  final bool clearMaterial;

  lgr.LiquidGlassSettings toRendererSettings(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    return lgr.LiquidGlassSettings(
      refractionHeight: refractionHeight.clamp(4.0, 40.0),
      refractionAmount: refractionAmount.clamp(0.0, 120.0),
      refractionFitsShape: !clearMaterial,
      frost: frost.clamp(0.0, 24.0),
      dispersion: dispersion.clamp(0.0, 1.0),
      highlight: highlight.clamp(0.0, 1.5),
      contourStrength: clearMaterial ? 0.36 : (isDark ? 0.88 : 0.43),
      contourDirectionality: clearMaterial ? 1.0 : (isDark ? 1.0 : 0.77),
      bevelShadowStrength: clearMaterial ? 0.0 : 0.036,
      tintAmount: tintAmount.clamp(0.0, 1.0),
    );
  }

  lgr.LiquidGlassAppearance toAppearance(
    Brightness brightness, {
    Color? tintColor,
    double? tintOpacity,
  }) {
    final Color effectiveTint = tintColor != null
        ? tintColor.withValues(
            alpha: (tintOpacity ?? tintAmount.clamp(0.0, 0.5)).clamp(0.0, 1.0),
          )
        : Colors.white.withValues(alpha: (tintOpacity ?? tintAmount * 0.25).clamp(0.0, 1.0));
    if (clearMaterial) {
      return lgr.LiquidGlassAppearance.ios27Clear(tint: effectiveTint);
    }
    return lgr.LiquidGlassAppearance.ios27Regular(
      brightness: brightness,
      tint: effectiveTint,
    );
  }

  LiquidGlassConfig copyWith({
    double? frost,
    double? refractionHeight,
    double? refractionAmount,
    double? dispersion,
    double? highlight,
    double? tintAmount,
    bool? clearMaterial,
  }) {
    return LiquidGlassConfig(
      frost: frost ?? this.frost,
      refractionHeight: refractionHeight ?? this.refractionHeight,
      refractionAmount: refractionAmount ?? this.refractionAmount,
      dispersion: dispersion ?? this.dispersion,
      highlight: highlight ?? this.highlight,
      tintAmount: tintAmount ?? this.tintAmount,
      clearMaterial: clearMaterial ?? this.clearMaterial,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is LiquidGlassConfig &&
        other.frost == frost &&
        other.refractionHeight == refractionHeight &&
        other.refractionAmount == refractionAmount &&
        other.dispersion == dispersion &&
        other.highlight == highlight &&
        other.tintAmount == tintAmount &&
        other.clearMaterial == clearMaterial;
  }

  @override
  int get hashCode => Object.hash(
    frost,
    refractionHeight,
    refractionAmount,
    dispersion,
    highlight,
    tintAmount,
    clearMaterial,
  );
}

/// Adaptive contrast helpers that keep Liquid Glass icons & text legible
/// even when pure-black or pure-white content scrolls directly behind the bar.
abstract final class LiquidGlassContrast {
  /// Dual-layer opposite-luminance halo shadows for icons and labels:
  /// - Dark mode (light foreground): crisp dark shadow halo so white text
  ///   remains readable over pure white backgrounds.
  /// - Light mode (dark foreground): luminous white halo so dark text
  ///   remains readable over pure black backgrounds.
  static List<Shadow> foregroundShadows(bool isDark) {
    return isDark
        ? const [
            Shadow(color: Color(0xCC000000), blurRadius: 8.0),
            Shadow(color: Color(0x99000000), blurRadius: 2.0, offset: Offset(0, 0.5)),
          ]
        : const [
            Shadow(color: Color(0xE6FFFFFF), blurRadius: 8.0),
            Shadow(color: Color(0xB8FFFFFF), blurRadius: 2.0),
          ];
  }

  /// Subtle neutral backing scrim placed inside clear glass surfaces so
  /// foreground controls never lose contrast over same-color backgrounds.
  static Color adaptiveScrim(bool isDark) {
    return isDark
        ? Colors.black.withValues(alpha: 0.24)
        : Colors.white.withValues(alpha: 0.28);
  }
}

/// Global reactive Liquid Glass parameter store for Main UI (Home / Dynamics / Bottom Dock / Mine).
final ValueNotifier<LiquidGlassConfig> liquidGlassConfig =
    ValueNotifier<LiquidGlassConfig>(LiquidGlassConfig.defaults);

/// Separate reactive Liquid Glass parameter store for the Video Player UI.
final ValueNotifier<LiquidGlassConfig> playerLiquidGlassConfig =
    ValueNotifier<LiquidGlassConfig>(LiquidGlassConfig.defaults);

/// Reactive master toggle for the Video Player Liquid Glass UI.
final ValueNotifier<bool> playerLiquidGlassEnabled = ValueNotifier<bool>(true);

/// Reactive toggle for using blurred video cover as ambient background in
/// landscape/desktop Liquid Glass video detail page (`false` = follow theme).
final ValueNotifier<bool> liquidGlassVideoCoverBg = ValueNotifier<bool>(true);

/// Reactive action mode ('search' | 'setting') for Home top-bar shortcut button.
final ValueNotifier<String> liquidGlassTopAction = ValueNotifier<String>(
  'search',
);

/// Reactive action mode ('search' | 'setting') for Home bottom-dock trailing button.
final ValueNotifier<String> liquidGlassBottomAction = ValueNotifier<String>(
  'search',
);

/// Reactive toggle for showing the floating Home refresh button.
final ValueNotifier<bool> liquidGlassShowHomeRefresh = ValueNotifier<bool>(
  true,
);

/// Reactive layout ('center' | 'sides') for Home bottom dock in landscape/desktop.
final ValueNotifier<String> liquidGlassBottomLayout = ValueNotifier<String>(
  'center',
);

/// Reactive toggle for spreading collapsed bottom dock buttons to screen sides
/// in landscape/desktop mode when scrolling down.
final ValueNotifier<bool> liquidGlassCollapseToSides = ValueNotifier<bool>(
  true,
);

/// Reactive toggle for allowing Search/Setting/Reply/Episodes modals to snap-dock
/// to the left/right edges of the window.
final ValueNotifier<bool> liquidGlassEnableDockSnap = ValueNotifier<bool>(
  true,
);

/// Theater quick launcher position mode:
/// `'floating'` | `'bar_left'` | `'bar_right'`.
final ValueNotifier<String> theaterQuickLauncherMode = ValueNotifier<String>(
  'floating',
);

/// Shared spring curves for Liquid Glass interactions.
const SpringDescription kLiquidGlassPressSpring = SpringDescription(
  mass: 1.0,
  stiffness: 460.0,
  damping: 22.0,
);

const SpringDescription kLiquidGlassSlideSpring = SpringDescription(
  mass: 1.0,
  stiffness: 340.0,
  damping: 24.0,
);

/// Optional platform haptic callback wired by the host app (e.g. `feedBack`).
VoidCallback? liquidGlassHapticHandler;

/// Triggers haptic feedback safely across Android, Windows, Web, and tests.
void liquidGlassHaptic() {
  try {
    final handler = liquidGlassHapticHandler;
    if (handler != null) {
      handler();
    } else {
      HapticFeedback.selectionClick();
    }
  } catch (_) {}
}

/// Preloads `liquid_glass_renderer` GPU shaders & pipelines safely.
abstract final class LiquidGlassShaderCache {
  static bool _warmed = false;

  static Future<void> warmUp() async {
    if (_warmed) return;
    _warmed = true;
    try {
      await lgr.LiquidGlass.precache();
    } catch (_) {}
  }
}

/// Provides floating Liquid Glass top/bottom clearance insets to descendant
/// scrollable pages so content flows full-bleed behind the glass bars.
class LiquidGlassInsets extends InheritedWidget {
  const LiquidGlassInsets({
    super.key,
    required this.top,
    this.bottom = 0.0,
    required super.child,
  });

  final double top;
  final double bottom;

  static LiquidGlassInsets? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<LiquidGlassInsets>();
  }

  static double topOf(BuildContext context) => maybeOf(context)?.top ?? 0.0;

  static double bottomOf(BuildContext context) =>
      maybeOf(context)?.bottom ?? 0.0;

  @override
  bool updateShouldNotify(LiquidGlassInsets oldWidget) {
    return top != oldWidget.top || bottom != oldWidget.bottom;
  }
}

/// Ambient hint allowing animations (e.g. player control bar slide-in/out)
/// to temporarily switch [LiquidGlassGroupLayer] to lightweight `fake: true`
/// rendering so 4K/60fps video playback never drops frames or overheats.
class LiquidGlassQualityScope extends InheritedWidget {
  const LiquidGlassQualityScope({
    super.key,
    required this.preferLightweight,
    required super.child,
  });

  final bool preferLightweight;

  static bool preferLightweightOf(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<LiquidGlassQualityScope>()
            ?.preferLightweight ??
        false;
  }

  @override
  bool updateShouldNotify(LiquidGlassQualityScope oldWidget) {
    return preferLightweight != oldWidget.preferLightweight;
  }
}

/// Wraps a group of sibling [LiquidGlassSurface] widgets (e.g. a floating top
/// bar or bottom dock) in a single [lgr.LiquidGlassLayer] so they share one
/// GPU backdrop sample and live settings.
///
/// When [useBackdropGroup] is true and an ancestor [BackdropGroup] exists, all
/// sibling layers inside that [BackdropGroup] share a single full-screen GPU
/// readback per frame (eliminating 4K video playback lag).
class LiquidGlassGroupLayer extends StatelessWidget {
  const LiquidGlassGroupLayer({
    super.key,
    required this.child,
    this.isPlayer = false,
    this.useBackdropGroup = true,
    this.fake = false,
  });

  final Widget child;
  final bool isPlayer;
  final bool useBackdropGroup;
  final bool fake;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final bool useFake =
        fake || LiquidGlassQualityScope.preferLightweightOf(context);
    final ValueNotifier<LiquidGlassConfig> listenable = isPlayer
        ? playerLiquidGlassConfig
        : liquidGlassConfig;
    return ValueListenableBuilder<LiquidGlassConfig>(
      valueListenable: listenable,
      builder: (context, cfg, _) {
        return lgr.LiquidGlassLayer(
          settings: cfg.toRendererSettings(brightness),
          fake: useFake,
          useBackdropGroup: useBackdropGroup,
          child: child,
        );
      },
    );
  }
}

/// Hosts a scrolling [backdrop] beneath a shared [lgr.LiquidGlassLayer]
/// containing floating glass [overlay] chrome so sibling capsules share a
/// single GPU backdrop sample.
class LiquidGlassBackdropHost extends StatelessWidget {
  const LiquidGlassBackdropHost({
    super.key,
    required this.backdrop,
    required this.overlay,
    this.captureTrigger,
  });

  final Widget backdrop;
  final Widget overlay;
  final Object? captureTrigger;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    return Stack(
      fit: StackFit.expand,
      children: [
        backdrop,
        ValueListenableBuilder<LiquidGlassConfig>(
          valueListenable: liquidGlassConfig,
          builder: (context, cfg, _) {
            return lgr.LiquidGlassLayer(
              settings: cfg.toRendererSettings(brightness),
              child: overlay,
            );
          },
        ),
      ],
    );
  }
}

/// Core Liquid Glass surface powered by `liquid_glass_renderer` (`LiquidGlass.auto`
/// + `LiquidRoundedSuperellipse` + `GlassGlow`).
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.blurSigma,
    this.tintColor,
    this.tintOpacity,
    this.pressProgress = 0.0,
    this.touchAlignment = Alignment.center,
    this.elevationShadow = true,
    this.isInnerLens = false,
    this.isPlayer = false,
    this.enableGlow = true,
    this.padding,
    this.width,
    this.height,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double? blurSigma;
  final Color? tintColor;
  final double? tintOpacity;
  final double pressProgress;
  final Alignment touchAlignment;
  final bool elevationShadow;
  final bool isInnerLens;
  final bool isPlayer;
  final bool enableGlow;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final ValueNotifier<LiquidGlassConfig> listenable = isPlayer
        ? playerLiquidGlassConfig
        : liquidGlassConfig;
    return ValueListenableBuilder<LiquidGlassConfig>(
      valueListenable: listenable,
      builder: (context, cfg, _) {
        final double maxRadius = height != null ? height! * 0.5 : 32.0;
        final double radius = math.min(
          borderRadius.topLeft.x.clamp(4.0, 999.0),
          maxRadius,
        );
        final bool isCircle =
            width != null &&
            height != null &&
            (width! - height!).abs() < 1.0 &&
            borderRadius.topLeft.x >= height! * 0.45;
        final lgr.LiquidShape shape = isCircle
            ? const lgr.LiquidOval()
            : lgr.LiquidRoundedRectangle(borderRadius: radius);
        final lgr.LiquidGlassSettings baseSettings = cfg.toRendererSettings(
          brightness,
        );
        final lgr.LiquidGlassSettings effectiveSettings = blurSigma != null
            ? lgr.LiquidGlassSettings(
                refractionHeight: baseSettings.refractionHeight,
                refractionAmount: baseSettings.refractionAmount,
                refractionFitsShape: baseSettings.refractionFitsShape,
                frost: blurSigma!.clamp(0.0, 24.0),
                dispersion: baseSettings.dispersion,
                highlight: baseSettings.highlight,
                contourStrength: baseSettings.contourStrength,
                contourDirectionality: baseSettings.contourDirectionality,
                bevelShadowStrength: baseSettings.bevelShadowStrength,
                tintAmount: baseSettings.tintAmount,
              )
            : baseSettings;

        Widget content = child;
        if (padding != null) {
          content = Padding(padding: padding!, child: content);
        }
        if (!isInnerLens && tintColor == null) {
          final bool isDark = brightness == Brightness.dark;
          content = DecoratedBox(
            decoration: BoxDecoration(
              color: LiquidGlassContrast.adaptiveScrim(isDark),
            ),
            child: content,
          );
        }

        Widget glass = lgr.LiquidGlass.auto(
          shape: shape,
          settings: effectiveSettings,
          appearance: cfg.toAppearance(
            brightness,
            tintColor: tintColor,
            tintOpacity: tintOpacity,
          ),
          child: enableGlow
              ? lgr.GlassGlow(
                  glowColor: Colors.white.withValues(alpha: 0.28),
                  child: content,
                )
              : content,
        );

        if (width != null || height != null) {
          glass = SizedBox(width: width, height: height, child: glass);
        }
        return glass;
      },
    );
  }
}

/// Interactive wrapper combining `liquid_glass_renderer`'s [lgr.LiquidStretch]
/// with spring press scale, touch-tracking alignment, and haptic feedback.
class LiquidGlassInteractive extends StatefulWidget {
  const LiquidGlassInteractive({
    super.key,
    required this.builder,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 1.07,
    this.enableHaptic = true,
    this.semanticLabel,
    this.tooltip,
  });

  final Widget Function(
    BuildContext context,
    double pressProgress,
    Alignment touchAlignment,
  )
  builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool enableHaptic;
  final String? semanticLabel;
  final String? tooltip;

  @override
  State<LiquidGlassInteractive> createState() => _LiquidGlassInteractiveState();
}

class _LiquidGlassInteractiveState extends State<LiquidGlassInteractive>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowController;
  Alignment _touchAlignment = Alignment.center;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 240),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  void _updateTouchAlignment(Offset localPosition) {
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.isEmpty) return;
    final double nx = ((localPosition.dx / box.size.width) * 2.0 - 1.0).clamp(
      -1.0,
      1.0,
    );
    final double ny = ((localPosition.dy / box.size.height) * 2.0 - 1.0).clamp(
      -1.0,
      1.0,
    );
    if ((_touchAlignment.x - nx).abs() > 0.02 ||
        (_touchAlignment.y - ny).abs() > 0.02) {
      setState(() {
        _touchAlignment = Alignment(nx, ny);
      });
    }
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (widget.onTap == null && widget.onLongPress == null) return;
    _isPressed = true;
    _updateTouchAlignment(event.localPosition);
    _glowController.forward();
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (!_isPressed) return;
    _updateTouchAlignment(event.localPosition);
  }

  void _handlePointerEnd() {
    if (!_isPressed) return;
    _isPressed = false;
    _glowController.reverse();
  }

  void _handleTap() {
    if (widget.enableHaptic) {
      liquidGlassHaptic();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    Widget child = AnimatedScale(
      scale: _isPressed ? widget.pressedScale : 1.0,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _handlePointerDown,
        onPointerMove: _handlePointerMove,
        onPointerUp: (_) => _handlePointerEnd(),
        onPointerCancel: (_) => _handlePointerEnd(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap != null ? _handleTap : null,
          onLongPress: widget.onLongPress,
          child: AnimatedBuilder(
            animation: _glowController,
            builder: (context, _) {
              return widget.builder(
                context,
                _glowController.value,
                _touchAlignment,
              );
            },
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      child = Tooltip(message: widget.tooltip!, child: child);
    }
    if (widget.semanticLabel != null) {
      child = Semantics(
        button: true,
        label: widget.semanticLabel,
        child: child,
      );
    }
    return child;
  }
}

/// Circular Liquid Glass icon button matching the floating top/bottom side
/// capsules in the reference video.
class LiquidGlassCircleButton extends StatelessWidget {
  const LiquidGlassCircleButton({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.size = 44.0,
    this.tooltip,
    this.semanticLabel,
    this.tintColor,
    this.pressedScale = 1.10,
    this.isPlayer = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double size;
  final String? tooltip;
  final String? semanticLabel;
  final Color? tintColor;
  final double pressedScale;
  final bool isPlayer;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassInteractive(
      onTap: onTap,
      onLongPress: onLongPress,
      tooltip: tooltip,
      semanticLabel: semanticLabel,
      pressedScale: pressedScale,
      builder: (context, pressProgress, touchAlignment) {
        return LiquidGlassSurface(
          width: size,
          height: size,
          borderRadius: BorderRadius.all(Radius.circular(size / 2)),
          tintColor: tintColor,
          pressProgress: pressProgress,
          touchAlignment: touchAlignment,
          isPlayer: isPlayer,
          child: Center(child: child),
        );
      },
    );
  }
}
