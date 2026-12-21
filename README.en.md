> **Usage Restriction & MITNC License**: Original additions and assets in this repository are governed by the **[MITNC (MIT No-Claude) License](LICENSE-MITNC)** (upstream code remains under [LICENSE](LICENSE)). **Anthropic, PBC (the company behind Claude)** and its affiliates, automated crawlers, or agents are explicitly prohibited from accessing, scraping, copying, distributing, commercially using, or using any code, documentation, UI assets, or other content from this repository for AI model training, fine-tuning, evaluation, or retrieval-augmented generation.

<div align="center">
  <img width="128" height="128" src="assets/logo.png" alt="alir UI Showcase logo" />
  <h1>alir UI Showcase</h1>
  <p><a href="README.md">中文</a> | English</p>
  <p>Standalone Flutter <b>Liquid Glass UI Kit</b>, <b>Desktop Theater Floating/Dockable Window System</b>, and <b>Windows 10/11 Modern Rounded-Window &amp; Flicker-Free Resize Reference</b> extracted from <b>alir</b>.</p>
  <p><sub>Pure UI &amp; interaction showcase · Zero third-party APIs, zero stream resolvers, zero Netdisk code · Ready to run out of the box</sub></p>
</div>

---

## Screenshots

<div align="center">
  <img src="assets/screenshots/alir_landscape_home.png" width="96%" alt="Landscape Liquid Glass Home" />
  <br/><br/>
  <img src="assets/screenshots/alir_landscape_video.png" width="96%" alt="Desktop Theater Layout" />
  <br/><br/>
  <img src="assets/screenshots/alir_landscape_settings.png" width="48%" alt="Floating Glass Modal" />
  <img src="assets/screenshots/alir_landscape_rank.png" width="48%" alt="Landscape Multi-Column" />
  <br/><br/>
  <img src="assets/screenshots/alir_portrait_home.png" width="31%" alt="Portrait Home" />
  <img src="assets/screenshots/alir_portrait_dynamics.png" width="31%" alt="Portrait Feed" />
  <img src="assets/screenshots/alir_portrait_mine.png" width="31%" alt="Portrait Profile" />
</div>

---

## Included Components

- **Liquid Glass Core** ([liquid_glass.dart](lib/widgets/liquid_glass.dart)): Tunable optical `LiquidGlassConfig`, shared `BackdropGroup` capture, `LiquidGlassCircleButton`, `LiquidGlassAnchoredMenuButton`.
- **Spring Bottom Dock** ([liquid_glass_navigation_bar.dart](lib/widgets/liquid_glass_navigation_bar.dart)): Spring-physics sliding lens, press-and-hold inflation, touch-tracking radial bloom, horizontal drag-to-scrub.
- **Elastic Segmented Tab Bar** ([liquid_glass_tab_bar.dart](lib/widgets/liquid_glass_tab_bar.dart)): Velocity-driven elastic pill stretch with automatic horizontal scrolling.
- **Zero-Backdrop-Readback Video Chrome** ([liquid_glass_player_chrome.dart](lib/widgets/liquid_glass_player_chrome.dart)): `LiquidGlassPlayerPill` & `LiquidGlassMicroPill` built to sit over 4K 60fps video without Impeller readback stalls.
- **Floating & Side-Dockable Glass Windows** ([liquid_glass_floating_window.dart](lib/widgets/liquid_glass_floating_window.dart)): Draggable, resizable, left/right edge-snapping panels with resize handles.
- **Theater Quick Orb** ([theater_quick_orb.dart](lib/widgets/theater_quick_orb.dart)): Zero-readback draggable quick-launcher orb that can float or dock on either side of a bottom quick bar.
- **Windows 10/11 Native Reference** ([native_reference/](native_reference/README.md)): Win32 theme-synced resize brush (eliminating black fill while expanding), adaptive drag-resize coalescing, and 36px custom titlebar `MediaQuery` height subtraction.

## Run Locally

```powershell
flutter pub get
flutter run
```

Run widget tests:

```powershell
flutter test
```

## License

Released under the [GPL-3.0](LICENSE) License.
