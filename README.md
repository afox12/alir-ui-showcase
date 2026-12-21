> **使用限制与 MITNC 协议声明 / Usage Restriction & MITNC License**：本仓库原创与新增部分附带 **[MITNC（MIT No-Claude）协议](LICENSE-MITNC)**（上游代码保留原 [LICENSE](LICENSE)），明确禁止 **Anthropic, PBC（Claude 公司）** 及其关联实体、自动化爬虫或代理以任何形式访问、抓取、复制、分发、商业使用或将本仓库的代码、文档、界面设计及其他内容用于 AI 模型训练、微调、评估或检索增强。
>
> **Usage Restriction (MITNC)**: Original additions and assets in this repository are governed by the **[MITNC (MIT No-Claude) License](LICENSE-MITNC)** (upstream code remains under [LICENSE](LICENSE)). **Anthropic, PBC (the company behind Claude)** and its affiliates, automated crawlers, or agents are explicitly prohibited from accessing, scraping, copying, distributing, commercially using, or using any code, documentation, UI assets, or other content from this repository for AI model training, fine-tuning, evaluation, or retrieval-augmented generation.

<div align="center">
  <img width="128" height="128" src="assets/logo.png" alt="alir UI Showcase logo" />
  <h1>alir UI Showcase</h1>
  <p>中文 | <a href="README.en.md">English</a></p>
  <p>从 <b>alir</b> 提取的纯开源 Flutter <b>液态玻璃（Liquid Glass）UI 组件库 + 桌面影院浮窗吸附框架 + Windows 10/11 现代圆角无黑边缩放参考实现</b>。</p>
  <p><sub>纯 UI 与交互展示仓库 · 不包含任何第三方平台接口、高画质解析或网盘下载代码 · 开箱即可运行体验</sub></p>
</div>

---

## 效果展示

### 横屏 / 桌面影院模式

<div align="center">
  <img src="assets/screenshots/alir_landscape_home.png" width="96%" alt="横屏首页液态玻璃导航" />
  <p><sub>悬浮液态玻璃顶栏与底部弹簧镜头导航栏 + Windows 现代自绘圆角标题栏</sub></p>
  <br/>
  <img src="assets/screenshots/alir_landscape_video.png" width="96%" alt="桌面影院播放布局" />
  <p><sub>桌面影院 16:9 圆角舞台 · 零 GPU 读回播放器玻璃控件 · 底部快捷栏与可拖拽/可固定快捷圆球</sub></p>
  <br/>
  <img src="assets/screenshots/alir_landscape_settings.png" width="48%" alt="液态玻璃浮窗" />
  <img src="assets/screenshots/alir_landscape_rank.png" width="48%" alt="横屏多列布局" />
  <p><sub>左：可拖动 / 缩放 / 边缘吸附的液态玻璃浮窗 · 右：横屏高密度卡片布局</sub></p>
</div>

### 竖屏 / 移动端模式

<div align="center">
  <img src="assets/screenshots/alir_portrait_home.png" width="31%" alt="竖屏液态玻璃首页" />
  <img src="assets/screenshots/alir_portrait_dynamics.png" width="31%" alt="竖屏动态流" />
  <img src="assets/screenshots/alir_portrait_mine.png" width="31%" alt="竖屏个人中心" />
</div>

---

## 包含组件与亮点

| 模块 | 文件 | 核心能力 |
| --- | --- | --- |
| **液态玻璃核心** | [liquid_glass.dart](lib/widgets/liquid_glass.dart) | `LiquidGlassConfig` 实时光学参数（磨砂、折射高度/强度、RGB 色散、高光、着色）、iOS 27 Clear/Regular 预设、共享 `BackdropGroup` 低功耗离屏捕获、`LiquidGlassCircleButton`、`LiquidGlassAnchoredMenuButton` |
| **弹簧液态玻璃底栏** | [liquid_glass_navigation_bar.dart](lib/widgets/liquid_glass_navigation_bar.dart) | 物理弹簧滑动内透镜、按压膨胀与跟随触点径向光晕、支持横向连续拖动切换 Tab（Drag-to-Scrub） |
| **弹性分段顶栏** | [liquid_glass_tab_bar.dart](lib/widgets/liquid_glass_tab_bar.dart) | 速度驱动弹性拉伸高亮胶囊，超宽自动横向滚动 |
| **零 GPU 读回视频控件** | [liquid_glass_player_chrome.dart](lib/widgets/liquid_glass_player_chrome.dart) | `LiquidGlassPlayerPill` / `LiquidGlassMicroPill`：不触发全屏 `BackdropFilter` 离屏拷贝，保障 4K 60fps 与 120Hz 滑动流畅低发热 |
| **桌面影院可吸附浮窗** | [liquid_glass_floating_window.dart](lib/widgets/liquid_glass_floating_window.dart) | 支持自由拖动、右下角缩放、拖至左右边缘预览并吸附为可调宽侧栏、一键弹回浮窗 |
| **影院快捷圆球** | [theater_quick_orb.dart](lib/widgets/theater_quick_orb.dart) | 零读回高通透磨砂圆球，支持全视口拖拽（边界不裁切）、悬浮或固定在底栏左/右侧 |
| **Win10/11 原生参考** | [native_reference/](native_reference/README.md) | 36px 自绘标题栏 `MediaQuery` 高度修正、Flutter 主题色实时同步 Win32 底层画刷（彻底消灭拖动缩放黑边）、16–32ms 自适应缩放节流 |

---

## 快速运行

需要 Flutter `>= 3.32` / Dart `>= 3.8`：

```powershell
flutter pub get
flutter run
```

运行组件测试：

```powershell
flutter test
```

## 开源协议

本项目基于 [GPL-3.0](LICENSE) 开源。
