#include "win32_window.h"

#include <dwmapi.h>
#include <flutter_windows.h>

#include "resource.h"

namespace {

/// Window attribute that enables dark mode window decorations.
///
/// Redefined in case the developer's machine has a Windows SDK older than
/// version 10.0.22000.0.
/// See: https://docs.microsoft.com/windows/win32/api/dwmapi/ne-dwmapi-dwmwindowattribute
#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE
#define DWMWA_USE_IMMERSIVE_DARK_MODE 20
#endif

#ifndef DWMWA_WINDOW_CORNER_PREFERENCE
#define DWMWA_WINDOW_CORNER_PREFERENCE 33
#endif
#ifndef DWMWCP_ROUND
#define DWMWCP_ROUND 2
#endif

constexpr const wchar_t kWindowClassName[] = L"FLUTTER_RUNNER_WIN32_WINDOW";

/// Registry key for app theme preference.
///
/// A value of 0 indicates apps should use dark mode. A non-zero or missing
/// value indicates apps should use light mode.
constexpr const wchar_t kGetPreferredBrightnessRegKey[] =
  L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize";
constexpr const wchar_t kGetPreferredBrightnessRegValue[] = L"AppsUseLightTheme";

// The number of Win32Window objects that currently exist.
static int g_active_window_count = 0;

constexpr UINT_PTR kResizeCoalesceTimerId = 0x5A1E;
constexpr UINT_PTR kStaleSurfaceGuardTimerId = 0x5A1F;
constexpr DWORD kMinResizeIntervalMs = 16;
constexpr DWORD kMaxResizeIntervalMs = 32;

bool WindowHasRegion(HWND const window) {
  HRGN probe = CreateRectRgn(0, 0, 0, 0);
  if (probe == nullptr) {
    return false;
  }
  const bool has_region = GetWindowRgn(window, probe) != ERROR;
  DeleteObject(probe);
  return has_region;
}

using EnableNonClientDpiScaling = BOOL __stdcall(HWND hwnd);

// Scale helper to convert logical scaler values to physical using passed in
// scale factor
int Scale(int source, double scale_factor) {
  return static_cast<int>(source * scale_factor);
}

// Dynamically loads the |EnableNonClientDpiScaling| from the User32 module.
// This API is only needed for PerMonitor V1 awareness mode.
void EnableFullDpiSupportIfAvailable(HWND hwnd) {
  HMODULE user32_module = LoadLibraryA("User32.dll");
  if (!user32_module) {
    return;
  }
  auto enable_non_client_dpi_scaling =
      reinterpret_cast<EnableNonClientDpiScaling*>(
          GetProcAddress(user32_module, "EnableNonClientDpiScaling"));
  if (enable_non_client_dpi_scaling != nullptr) {
    enable_non_client_dpi_scaling(hwnd);
  }
  FreeLibrary(user32_module);
}

}  // namespace

// Manages the Win32Window's window class registration.
class WindowClassRegistrar {
 public:
  ~WindowClassRegistrar() = default;

  // Returns the singleton registrar instance.
  static WindowClassRegistrar* GetInstance() {
    if (!instance_) {
      instance_ = new WindowClassRegistrar();
    }
    return instance_;
  }

  // Returns the name of the window class, registering the class if it hasn't
  // previously been registered.
  const wchar_t* GetWindowClass();

  // Unregisters the window class. Should only be called if there are no
  // instances of the window.
  void UnregisterWindowClass();

 private:
  WindowClassRegistrar() = default;

  static WindowClassRegistrar* instance_;

  bool class_registered_ = false;
};

WindowClassRegistrar* WindowClassRegistrar::instance_ = nullptr;

const wchar_t* WindowClassRegistrar::GetWindowClass() {
  if (!class_registered_) {
    WNDCLASS window_class{};
    window_class.hCursor = LoadCursor(nullptr, IDC_ARROW);
    window_class.lpszClassName = kWindowClassName;
    window_class.style = 0;
    window_class.cbClsExtra = 0;
    window_class.cbWndExtra = 0;
    window_class.hInstance = GetModuleHandle(nullptr);
    window_class.hIcon =
        LoadIcon(window_class.hInstance, MAKEINTRESOURCE(IDI_APP_ICON));
    window_class.hbrBackground = 0;
    window_class.lpszMenuName = nullptr;
    window_class.lpfnWndProc = Win32Window::WndProc;
    RegisterClass(&window_class);
    class_registered_ = true;
  }
  return kWindowClassName;
}

void WindowClassRegistrar::UnregisterWindowClass() {
  UnregisterClass(kWindowClassName, nullptr);
  class_registered_ = false;
}

Win32Window::Win32Window() {
  ++g_active_window_count;
}

Win32Window::~Win32Window() {
  --g_active_window_count;
  Destroy();
}

bool Win32Window::Create(const std::wstring& title,
                         const Point& origin,
                         const Size& size) {
  Destroy();

  const wchar_t* window_class =
      WindowClassRegistrar::GetInstance()->GetWindowClass();

  const POINT target_point = {static_cast<LONG>(origin.x),
                              static_cast<LONG>(origin.y)};
  HMONITOR monitor = MonitorFromPoint(target_point, MONITOR_DEFAULTTONEAREST);
  UINT dpi = FlutterDesktopGetDpiForMonitor(monitor);
  double scale_factor = dpi / 96.0;

  HWND window = CreateWindow(
      window_class, title.c_str(), WS_OVERLAPPEDWINDOW | WS_CLIPCHILDREN,
      Scale(origin.x, scale_factor), Scale(origin.y, scale_factor),
      Scale(size.width, scale_factor), Scale(size.height, scale_factor),
      nullptr, nullptr, GetModuleHandle(nullptr), this);

  if (!window) {
    return false;
  }

  UpdateTheme(window);

  return OnCreate();
}

bool Win32Window::Show() {
  return ShowWindow(window_handle_, SW_SHOWNORMAL);
}

// static
LRESULT CALLBACK Win32Window::WndProc(HWND const window,
                                      UINT const message,
                                      WPARAM const wparam,
                                      LPARAM const lparam) noexcept {
  if (message == WM_NCCREATE) {
    auto window_struct = reinterpret_cast<CREATESTRUCT*>(lparam);
    SetWindowLongPtr(window, GWLP_USERDATA,
                     reinterpret_cast<LONG_PTR>(window_struct->lpCreateParams));

    auto that = static_cast<Win32Window*>(window_struct->lpCreateParams);
    EnableFullDpiSupportIfAvailable(window);
    that->window_handle_ = window;
  } else if (Win32Window* that = GetThisFromHandle(window)) {
    return that->MessageHandler(window, message, wparam, lparam);
  }

  return DefWindowProc(window, message, wparam, lparam);
}

LRESULT
Win32Window::MessageHandler(HWND hwnd,
                            UINT const message,
                            WPARAM const wparam,
                            LPARAM const lparam) noexcept {
  switch (message) {
    case WM_SYSCOMMAND:
      if (wparam == SC_KEYMENU && (lparam >> 16) <= 0) {
        return 0;
      }
    break;

    case WM_DESTROY:
      window_handle_ = nullptr;
      Destroy();
      if (quit_on_close_) {
        PostQuitMessage(0);
      }
      return 0;

    case WM_DPICHANGED: {
      auto newRectSize = reinterpret_cast<RECT*>(lparam);
      LONG newWidth = newRectSize->right - newRectSize->left;
      LONG newHeight = newRectSize->bottom - newRectSize->top;

      SetWindowPos(hwnd, nullptr, newRectSize->left, newRectSize->top, newWidth,
                   newHeight, SWP_NOZORDER | SWP_NOACTIVATE);

      return 0;
    }
    case WM_ERASEBKGND: {
      // Because WS_CLIPCHILDREN is set on this parent window, FillRect only
      // paints newly exposed resize margins outside the Flutter child HWND
      // (zero flicker on Flutter content, zero black fill while expanding).
      if (background_brush_ != nullptr) {
        HDC hdc = reinterpret_cast<HDC>(wparam);
        RECT rect;
        GetClientRect(hwnd, &rect);
        FillRect(hdc, &rect, background_brush_);
      }
      return 1;
    }

    case WM_PAINT: {
      PAINTSTRUCT ps;
      HDC hdc = BeginPaint(hwnd, &ps);
      if (background_brush_ != nullptr) {
        FillRect(hdc, &ps.rcPaint, background_brush_);
      }
      EndPaint(hwnd, &ps);
      return 0;
    }

    case WM_ENTERSIZEMOVE:
      in_size_move_ = true;
      resize_pending_ = false;
      adaptive_resize_interval_ms_ = kMinResizeIntervalMs;
      KillTimer(hwnd, kStaleSurfaceGuardTimerId);
      break;

    case WM_EXITSIZEMOVE: {
      in_size_move_ = false;
      KillTimer(hwnd, kResizeCoalesceTimerId);
      resize_pending_ = false;
      if (child_content_ != nullptr) {
        RECT rect = GetClientArea();
        SetWindowPos(child_content_, nullptr, rect.left, rect.top,
                     rect.right - rect.left, rect.bottom - rect.top,
                     SWP_NOZORDER | SWP_NOACTIVATE);
        OnSizeJump();
      }
      break;
    }

    case WM_TIMER: {
      if (wparam == kResizeCoalesceTimerId) {
        KillTimer(hwnd, kResizeCoalesceTimerId);
        resize_pending_ = false;
        if (child_content_ != nullptr) {
          RECT rect = GetClientArea();
          const DWORD t0 = GetTickCount();
          SetWindowPos(child_content_, nullptr, rect.left, rect.top,
                       rect.right - rect.left, rect.bottom - rect.top,
                       SWP_NOZORDER | SWP_NOACTIVATE | SWP_DEFERERASE);
          const DWORD elapsed = GetTickCount() - t0;
          const DWORD next = elapsed + 4;
          adaptive_resize_interval_ms_ =
              next < kMinResizeIntervalMs
                  ? kMinResizeIntervalMs
                  : (next > kMaxResizeIntervalMs ? kMaxResizeIntervalMs : next);
          last_child_resize_tick_ = GetTickCount();
        }
        return 0;
      }
      if (wparam == kStaleSurfaceGuardTimerId) {
        // Guard against flutter/flutter#194679 (stale surface after quick
        // maximize -> restore transitions).
        KillTimer(hwnd, kStaleSurfaceGuardTimerId);
        if (!in_size_move_) {
          OnSizeJump();
        }
        return 0;
      }
      break;
    }

    case WM_SIZING: {
      // Clear any rounded HRGN once on the first pixel of an edge-drag resize
      // so expanding the window never clips against the old smaller region.
      if (GetPropW(hwnd, L"NativeAPIShaped") != nullptr &&
          WindowHasRegion(hwnd)) {
        SetWindowRgn(hwnd, nullptr, FALSE);
      }
      break;
    }

    case WM_SIZE: {
      if (wparam == SIZE_MINIMIZED) {
        return 0;
      }
      if (wparam == SIZE_MAXIMIZED && WindowHasRegion(hwnd)) {
        SetWindowRgn(hwnd, nullptr, FALSE);
      }
      if (child_content_ != nullptr) {
        if (in_size_move_) {
          // Adaptive drag-resize coalescing: preserves existing child pixels
          // (no SWP_NOCOPYBITS black wipe) while bounding resize rate to 16-32ms.
          const DWORD now = GetTickCount();
          if (now - last_child_resize_tick_ >= adaptive_resize_interval_ms_) {
            KillTimer(hwnd, kResizeCoalesceTimerId);
            resize_pending_ = false;
            RECT rect = GetClientArea();
            SetWindowPos(child_content_, nullptr, rect.left, rect.top,
                         rect.right - rect.left, rect.bottom - rect.top,
                         SWP_NOZORDER | SWP_NOACTIVATE | SWP_DEFERERASE);
            const DWORD elapsed = GetTickCount() - now;
            const DWORD next = elapsed + 4;
            adaptive_resize_interval_ms_ =
                next < kMinResizeIntervalMs
                    ? kMinResizeIntervalMs
                    : (next > kMaxResizeIntervalMs ? kMaxResizeIntervalMs
                                                   : next);
            last_child_resize_tick_ = GetTickCount();
          } else if (!resize_pending_) {
            resize_pending_ = true;
            SetTimer(hwnd, kResizeCoalesceTimerId,
                     adaptive_resize_interval_ms_, nullptr);
          }
        } else {
          // Non-interactive size jump (maximize / restore / fullscreen):
          // resize without copying stale pixels and force an immediate redraw.
          RECT rect = GetClientArea();
          SetWindowPos(child_content_, nullptr, rect.left, rect.top,
                       rect.right - rect.left, rect.bottom - rect.top,
                       SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOCOPYBITS);
          last_child_resize_tick_ = GetTickCount();
          OnSizeJump();
          SetTimer(hwnd, kStaleSurfaceGuardTimerId, 120, nullptr);
        }
      }
      return 0;
    }

    case WM_ACTIVATE:
      if (child_content_ != nullptr) {
        SetFocus(child_content_);
      }
      return 0;

//    case WM_DWMCOLORIZATIONCOLORCHANGED:
//      UpdateTheme(hwnd);
//      return 0;
  }

  return DefWindowProc(window_handle_, message, wparam, lparam);
}

void Win32Window::Destroy() {
  OnDestroy();

  if (background_brush_ != nullptr) {
    DeleteObject(background_brush_);
    background_brush_ = nullptr;
  }

  if (window_handle_) {
    DestroyWindow(window_handle_);
    window_handle_ = nullptr;
  }
  if (g_active_window_count == 0) {
    WindowClassRegistrar::GetInstance()->UnregisterWindowClass();
  }
}

void Win32Window::SetBackgroundColor(COLORREF color) {
  if (background_brush_ != nullptr && background_color_ == color) {
    return;
  }
  background_color_ = color;
  if (background_brush_ != nullptr) {
    DeleteObject(background_brush_);
  }
  background_brush_ = CreateSolidBrush(color);
}

Win32Window* Win32Window::GetThisFromHandle(HWND const window) noexcept {
  return reinterpret_cast<Win32Window*>(
      GetWindowLongPtr(window, GWLP_USERDATA));
}

void Win32Window::SetChildContent(HWND content) {
  child_content_ = content;
  SetParent(content, window_handle_);
  RECT frame = GetClientArea();

  MoveWindow(content, frame.left, frame.top, frame.right - frame.left,
             frame.bottom - frame.top, true);

  SetFocus(child_content_);
}

RECT Win32Window::GetClientArea() {
  RECT frame;
  GetClientRect(window_handle_, &frame);
  return frame;
}

HWND Win32Window::GetHandle() {
  return window_handle_;
}

void Win32Window::SetQuitOnClose(bool quit_on_close) {
  quit_on_close_ = quit_on_close;
}

bool Win32Window::OnCreate() {
  // No-op; provided for subclasses.
  return true;
}

void Win32Window::OnDestroy() {
  // No-op; provided for subclasses.
}

void Win32Window::OnSizeJump() {
  // No-op; provided for subclasses.
}

void Win32Window::UpdateTheme(HWND const window) {
  DWORD light_mode;
  DWORD light_mode_size = sizeof(light_mode);
  LSTATUS result = RegGetValue(HKEY_CURRENT_USER, kGetPreferredBrightnessRegKey,
                               kGetPreferredBrightnessRegValue,
                               RRF_RT_REG_DWORD, nullptr, &light_mode,
                               &light_mode_size);

  if (result == ERROR_SUCCESS) {
    BOOL enable_dark_mode = light_mode == 0;
    DwmSetWindowAttribute(window, DWMWA_USE_IMMERSIVE_DARK_MODE,
                          &enable_dark_mode, sizeof(enable_dark_mode));
    SetBackgroundColor(enable_dark_mode ? RGB(20, 18, 24) : RGB(254, 247, 255));
  } else {
    SetBackgroundColor(RGB(254, 247, 255));
  }

  // Enable native DWM rounded corners on Windows 11 (Windows 10 uses
  // nativeapi Window::SetShape via WindowController so shape + shadow stay in sync).
  DWORD corner_preference = DWMWCP_ROUND;
  DwmSetWindowAttribute(window, DWMWA_WINDOW_CORNER_PREFERENCE,
                        &corner_preference, sizeof(corner_preference));
}
