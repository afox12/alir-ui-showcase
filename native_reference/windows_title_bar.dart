import 'dart:io' show Platform;

import 'package:alir/common/constants.dart';
import 'package:alir/utils/desktop/window_controller.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:material_ui/material_ui.dart';

/// Windows 自绘现代标题栏壳层（隐藏系统原生标题栏后在 Flutter 内绘制，
/// 彻底兼容 Win10 / Win11 现代圆角窗口，全屏播放时自动隐藏）。
class WindowsCustomTitleBarShell extends StatelessWidget {
  const WindowsCustomTitleBarShell({
    super.key,
    required this.child,
  });

  final Widget child;

  static const double kTitleBarHeight = 36.0;
  static const MethodChannel _windowBgChannel = MethodChannel('alir/window_bg');
  static int? _lastSyncedBgArgb;

  static void _syncWindowBackgroundColor(Color surface) {
    final int argb = surface.toARGB32();
    if (_lastSyncedBgArgb == argb) return;
    _lastSyncedBgArgb = argb;
    _windowBgChannel.invokeMethod<void>('setBackgroundColor', argb).ignore();
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isWindows) return child;
    final WindowController winCtr = WindowController.instance;
    return ValueListenableBuilder<bool>(
      valueListenable: winCtr.isFullScreenNotifier,
      child: child,
      builder: (context, isFullScreen, appChild) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme cs = theme.colorScheme;
        _syncWindowBackgroundColor(cs.surface);
        final bool isDark = cs.brightness == Brightness.dark;
        final MediaQueryData mq = MediaQuery.of(context);
        final double contentHeight = isFullScreen
            ? mq.size.height
            : (mq.size.height - kTitleBarHeight).clamp(0.0, double.infinity);

        return Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                if (!isFullScreen)
                  Material(
                    color: cs.surface,
                    child: Container(
                      height: kTitleBarHeight,
                      decoration: BoxDecoration(
                        color: cs.surface,
                        border: Border(
                          bottom: BorderSide(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.black.withValues(alpha: 0.06),
                            width: 0.5,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onPanStart: (_) => winCtr.startDragging(),
                              onDoubleTap: winCtr.toggleMaximize,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 12),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(4),
                                      ),
                                      child: Image.asset(
                                        'assets/images/logo/logo.png',
                                        width: 16,
                                        height: 16,
                                        filterQuality: FilterQuality.medium,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      Constants.windowTitle,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: cs.onSurface.withValues(
                                          alpha: 0.86,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          _WinCaptionButton(
                            tooltip: '最小化',
                            icon: Icons.remove_rounded,
                            iconSize: 16,
                            onTap: winCtr.minimize,
                          ),
                          ValueListenableBuilder<bool>(
                            valueListenable: winCtr.isMaximizedNotifier,
                            builder: (context, isMax, _) => _WinCaptionButton(
                              tooltip: isMax ? '向下还原' : '最大化',
                              icon: isMax
                                  ? Icons.filter_none_rounded
                                  : Icons.crop_square_rounded,
                              iconSize: isMax ? 13 : 15,
                              onTap: winCtr.toggleMaximize,
                            ),
                          ),
                          _WinCaptionButton(
                            tooltip: '关闭',
                            icon: Icons.close_rounded,
                            iconSize: 16,
                            isClose: true,
                            onTap: winCtr.closeWindow,
                          ),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: MediaQuery(
                    data: mq.copyWith(
                      size: Size(mq.size.width, contentHeight),
                    ),
                    child: appChild!,
                  ),
                ),
              ],
            ),
            if (winCtr.isWin10Frameless && !isFullScreen)
              ValueListenableBuilder<bool>(
                valueListenable: winCtr.isMaximizedNotifier,
                builder: (context, isMax, _) {
                  if (isMax) return const SizedBox.shrink();
                  return IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(10),
                        ),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.12)
                              : Colors.black.withValues(alpha: 0.10),
                          width: 1.0,
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _WinCaptionButton extends StatefulWidget {
  const _WinCaptionButton({
    required this.tooltip,
    required this.icon,
    required this.iconSize,
    required this.onTap,
    this.isClose = false,
  });

  final String tooltip;
  final IconData icon;
  final double iconSize;
  final VoidCallback onTap;
  final bool isClose;

  @override
  State<_WinCaptionButton> createState() => _WinCaptionButtonState();
}

class _WinCaptionButtonState extends State<_WinCaptionButton> {
  bool _hovered = false;
  int? _downPointer;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool isDark = cs.brightness == Brightness.dark;
    final Color bg = _hovered
        ? (widget.isClose
              ? const Color(0xFFE81123)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.06)))
        : Colors.transparent;
    final Color fg = (_hovered && widget.isClose)
        ? Colors.white
        : cs.onSurface.withValues(alpha: 0.86);

    return Semantics(
      label: widget.tooltip,
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _downPointer = null;
        }),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            if (e.buttons == 1) {
              _downPointer = e.pointer;
            }
          },
          onPointerUp: (e) {
            if (_downPointer == e.pointer) {
              _downPointer = null;
              final box = context.findRenderObject() as RenderBox?;
              if (box != null && box.size.contains(e.localPosition)) {
                widget.onTap();
              }
            }
          },
          onPointerCancel: (_) => _downPointer = null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            width: 46,
            height: WindowsCustomTitleBarShell.kTitleBarHeight,
            color: bg,
            alignment: Alignment.center,
            child: Icon(
              widget.icon,
              size: widget.iconSize,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}
