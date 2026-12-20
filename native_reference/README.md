# Windows 10 / 11 Native Rounded Window & Smooth Resize Reference

This directory contains the production C++ Win32 runner & Flutter titlebar shell extracted from **alir** as a standalone reference for Flutter Windows apps.

## Problems Solved

1. **Windows 10 Frameless Rounded Corners + Symmetric Contour Shadow**
   - Windows 11 uses native `DWMWA_WINDOW_CORNER_PREFERENCE = DWMWCP_ROUND`.
   - Windows 10 pairs `window_manager` / `nativeapi` `setFrameless(true)` + `setShape(roundedRect)` + `hasShadow = true`, and clears the rounded `HRGN` during `WM_SIZING` / `SIZE_MAXIMIZED` so expanding never clips against the previous smaller region.
2. **Eliminating Black Fill During Drag-Resize**
   - `Win32Window` (`win32_window.h` / `win32_window.cpp`) maintains a `background_brush_` painted in `WM_ERASEBKGND` and `WM_PAINT`. Because the parent HWND uses `WS_CLIPCHILDREN`, painting fills only newly exposed resize margins outside Flutter's child HWND (zero flicker).
   - `FlutterWindow` (`flutter_window.h` / `flutter_window.cpp`) exposes a lightweight `alir/window_bg` `MethodChannel` so `WindowsCustomTitleBarShell` (`windows_title_bar.dart`) syncs `Theme.of(context).colorScheme.surface` live into Win32 — matching light, dark, and dynamic Material You themes pixel-for-pixel.
   - Drag-resize coalesces child HWND updates (`16–32ms`) without `SWP_NOCOPYBITS`, preserving old rendered pixels while keeping CPU usage flat.
3. **Accurate Viewport Height with Custom 36px Titlebar**
   - `WindowsCustomTitleBarShell` wraps the app outside the inner `MediaQuery` and subtracts `kTitleBarHeight` (`36.0`) from `MediaQuery.size.height` when not in OS fullscreen, preventing bottom controls from clipping by 36px in windowed fullscreen mode.
