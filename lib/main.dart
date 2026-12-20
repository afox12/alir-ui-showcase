import 'package:alir_ui_showcase/alir_ui_showcase.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const AlirUiShowcaseApp());
}

/// Interactive showcase for alir's Liquid Glass UI kit & Desktop Theater Mode.
/// Zero third-party API calls, zero stream resolvers, zero Netdisk code.
class AlirUiShowcaseApp extends StatefulWidget {
  const AlirUiShowcaseApp({super.key});

  @override
  State<AlirUiShowcaseApp> createState() => _AlirUiShowcaseAppState();
}

class _AlirUiShowcaseAppState extends State<AlirUiShowcaseApp> {
  ThemeMode _themeMode = ThemeMode.dark;
  Color _seedColor = const Color(0xFFFF6699);

  static const List<(String, Color)> _seeds = [
    ('Sakura Pink', Color(0xFFFF6699)),
    ('Sky Blue', Color(0xFF42A5F5)),
    ('Emerald', Color(0xFF26C485)),
    ('Nebula Violet', Color(0xFF8E7CFF)),
    ('Coral Amber', Color(0xFFFF7A59)),
  ];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'alir UI Showcase · Liquid Glass & Theater',
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: _seedColor,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: _seedColor,
        brightness: Brightness.dark,
      ),
      home: _ShowcaseHome(
        themeMode: _themeMode,
        seedColor: _seedColor,
        seeds: _seeds,
        onToggleTheme: () => setState(() {
          _themeMode = _themeMode == ThemeMode.dark
              ? ThemeMode.light
              : ThemeMode.dark;
        }),
        onSelectSeed: (c) => setState(() => _seedColor = c),
      ),
    );
  }
}

class _ShowcaseHome extends StatefulWidget {
  const _ShowcaseHome({
    required this.themeMode,
    required this.seedColor,
    required this.seeds,
    required this.onToggleTheme,
    required this.onSelectSeed,
  });

  final ThemeMode themeMode;
  final Color seedColor;
  final List<(String, Color)> seeds;
  final VoidCallback onToggleTheme;
  final ValueChanged<Color> onSelectSeed;

  @override
  State<_ShowcaseHome> createState() => _ShowcaseHomeState();
}

class _ShowcaseHomeState extends State<_ShowcaseHome> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool isDark = cs.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              child: Image.asset('assets/logo.png', width: 26, height: 26),
            ),
            const SizedBox(width: 10),
            const Text(
              'alir UI Showcase',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: 0,
                icon: Icon(Icons.smartphone_rounded, size: 17),
                label: Text('Liquid Glass'),
              ),
              ButtonSegment(
                value: 1,
                icon: Icon(Icons.theaters_rounded, size: 17),
                label: Text('Theater'),
              ),
              ButtonSegment(
                value: 2,
                icon: Icon(Icons.tune_rounded, size: 17),
                label: Text('Optics'),
              ),
            ],
            selected: {_section},
            onSelectionChanged: (v) => setState(() => _section = v.first),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: widget.onToggleTheme,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: _section,
        children: [
          const _MobileLiquidGlassDemo(),
          const _DesktopTheaterDemo(),
          _OpticsStudioDemo(
            seedColor: widget.seedColor,
            seeds: widget.seeds,
            onSelectSeed: widget.onSelectSeed,
            onToggleTheme: widget.onToggleTheme,
          ),
        ],
      ),
    );
  }
}

/// Tab 1: Mobile Liquid Glass top segmented capsule + bottom spring dock
/// sharing a single [BackdropGroup] for low GPU readback overhead.
class _MobileLiquidGlassDemo extends StatefulWidget {
  const _MobileLiquidGlassDemo();

  @override
  State<_MobileLiquidGlassDemo> createState() => _MobileLiquidGlassDemoState();
}

class _MobileLiquidGlassDemoState extends State<_MobileLiquidGlassDemo>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtr = TabController(length: 4, vsync: this);
  int _navIndex = 0;

  static const _tabs = ['Recommend', 'Popular', 'Anime', 'Live'];
  static const _destinations = [
    LiquidGlassNavDestination(
      label: 'Home',
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home_rounded),
    ),
    LiquidGlassNavDestination(
      label: 'Feed',
      icon: Icon(Icons.bolt_outlined),
      selectedIcon: Icon(Icons.bolt_rounded),
    ),
    LiquidGlassNavDestination(
      label: 'Library',
      icon: Icon(Icons.bookmark_border_rounded),
      selectedIcon: Icon(Icons.bookmark_rounded),
    ),
    LiquidGlassNavDestination(
      label: 'Mine',
      icon: Icon(Icons.person_outline_rounded),
      selectedIcon: Icon(Icons.person_rounded),
    ),
  ];

  static const List<(String, String, List<Color>)> _cards = [
    (
      'Spring-Physics Liquid Glass Dock',
      'Drag horizontally across the bottom dock to scrub between tabs',
      [Color(0xFF4158D0), Color(0xFFC850C0)],
    ),
    (
      'Shared BackdropGroup Readback',
      'Top bar and bottom dock share one GPU backdrop capture on Impeller',
      [Color(0xFF0093E9), Color(0xFF80D0C7)],
    ),
    (
      'Velocity-Driven Elastic Stretch',
      'Active pill stretches smoothly with swipe velocity and touch bloom',
      [Color(0xFFFBAB7E), Color(0xFFF7CE68)],
    ),
    (
      'Adaptive Light & Dark Scrim',
      'Specular rim and contrast scrim automatically adapt to brightness',
      [Color(0xFF11998E), Color(0xFF38EF7D)],
    ),
    (
      'Zero-Readback Video Chrome',
      'Player controls use cached gradient shaders to keep 4K 60fps cool',
      [Color(0xFF667EEA), Color(0xFF764BA2)],
    ),
    (
      'Desktop Floating & Dockable Panels',
      'Switch to the Theater tab to drag, resize, and edge-dock windows',
      [Color(0xFFFF6A88), Color(0xFFFF99AC)],
    ),
  ];

  @override
  void dispose() {
    _tabCtr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return BackdropGroup(
      child: Stack(
        fit: StackFit.expand,
        children: [
          GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 76, 16, 108),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 340,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.45,
            ),
            itemCount: _cards.length,
            itemBuilder: (context, index) {
              final (title, subtitle, colors) = _cards[index];
              return ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(18)),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          // Floating Liquid Glass top bar
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: LiquidGlassGroupLayer(
              child: Row(
                children: [
                  LiquidGlassCircleButton(
                    size: 44,
                    tooltip: 'Search',
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Floating search modal trigger'),
                        duration: Duration(milliseconds: 900),
                      ),
                    ),
                    child: Icon(Icons.search_rounded, color: cs.onSurface),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: LiquidGlassTabBar(
                          controller: _tabCtr,
                          labels: _tabs,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  LiquidGlassAnchoredMenuButton<String>(
                    tooltip: 'Quick preset',
                    initialValue: liquidGlassConfig.value.clearMaterial
                        ? 'clear'
                        : 'regular',
                    itemsBuilder: (_) => const [
                      LiquidGlassMenuOption(
                        value: 'clear',
                        label: 'iOS 27 Clear Preset',
                      ),
                      LiquidGlassMenuOption(
                        value: 'regular',
                        label: 'iOS 27 Regular Preset',
                      ),
                    ],
                    onSelected: (v) {
                      liquidGlassConfig.value = v == 'clear'
                          ? LiquidGlassConfig.defaults
                          : LiquidGlassConfig.ios27Regular;
                    },
                    child: LiquidGlassSurface(
                      width: 44,
                      height: 44,
                      borderRadius: const BorderRadius.all(Radius.circular(22)),
                      child: Center(
                        child: Icon(
                          Icons.more_horiz_rounded,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Floating Liquid Glass bottom navigation dock
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: LiquidGlassNavigationBar(
              selectedIndex: _navIndex,
              destinations: _destinations,
              onDestinationSelected: (i) => setState(() => _navIndex = i),
              trailingAction: LiquidGlassCircleButton(
                size: 50,
                tooltip: 'Quick action',
                onTap: () => setState(
                  () => _navIndex = (_navIndex + 1) % _destinations.length,
                ),
                child: Icon(Icons.play_arrow_rounded, color: cs.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tab 2: Desktop Theater Mode demo — 16:9 stage + zero-readback player chrome
/// + draggable/resizable/dockable floating panels + floating/bar-dockable orb.
class _DesktopTheaterDemo extends StatefulWidget {
  const _DesktopTheaterDemo();

  @override
  State<_DesktopTheaterDemo> createState() => _DesktopTheaterDemoState();
}

class _DesktopTheaterDemoState extends State<_DesktopTheaterDemo> {
  final GlobalKey<TheaterQuickOrbOverlayState> _orbKey = GlobalKey();

  bool _showComments = true;
  bool _showPlaylist = false;
  LiquidGlassDockSide _commentsDock = LiquidGlassDockSide.right;
  LiquidGlassDockSide _playlistDock = LiquidGlassDockSide.none;
  double _commentsDockW = 300;
  double _playlistDockW = 280;
  Rect _commentsRect = const Rect.fromLTWH(420, 48, 320, 380);
  Rect _playlistRect = const Rect.fromLTWH(48, 48, 300, 360);
  LiquidGlassDockSide _snapPreview = LiquidGlassDockSide.none;
  String _orbMode = 'floating'; // 'floating' | 'bar_left' | 'bar_right'
  bool _orbExpanded = false;
  double _mockSpeed = 1.0;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool isDark = cs.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final Size viewport = constraints.biggest;
        final bool canDock = viewport.width >= 720;
        final double leftDockW = canDock
            ? (_showComments && _commentsDock == LiquidGlassDockSide.left
                  ? _commentsDockW
                  : (_showPlaylist && _playlistDock == LiquidGlassDockSide.left
                        ? _playlistDockW
                        : 0.0))
            : 0.0;
        final double rightDockW = canDock
            ? (_showComments && _commentsDock == LiquidGlassDockSide.right
                  ? _commentsDockW
                  : (_showPlaylist && _playlistDock == LiquidGlassDockSide.right
                        ? _playlistDockW
                        : 0.0))
            : 0.0;

        final Widget? barOrb =
            (_orbMode == 'bar_left' || _orbMode == 'bar_right')
            ? GestureDetector(
                onTap: () => _orbKey.currentState?.toggleMenu(),
                child: TheaterQuickOrbVisual(
                  colorScheme: cs,
                  expanded: _orbExpanded,
                ),
              )
            : null;

        return Stack(
          fit: StackFit.expand,
          children: [
            // Ambient backdrop gradient
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.25),
                  radius: 1.1,
                  colors: isDark
                      ? [
                          cs.primary.withValues(alpha: 0.22),
                          cs.surface,
                        ]
                      : [
                          cs.primary.withValues(alpha: 0.14),
                          cs.surface,
                        ],
                ),
              ),
            ),
            // Centered 16:9 Theater Stage (auto-avoids docked side panels)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              left: leftDockW + 24,
              right: rightDockW + 24,
              top: 20,
              bottom: 86,
              child: Center(
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.all(Radius.circular(16)),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                cs.primaryContainer,
                                cs.tertiaryContainer,
                              ],
                            ),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.play_circle_fill_rounded,
                                  size: 64,
                                  color: cs.onPrimaryContainer.withValues(
                                    alpha: 0.85,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Desktop Theater 16:9 Stage (${_mockSpeed.toStringAsFixed(1)}x)',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: cs.onPrimaryContainer,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Drag panels to the left/right edges to dock • Hold speed pill to test',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: cs.onPrimaryContainer.withValues(
                                      alpha: 0.78,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Top zero-readback player glass pills
                        Positioned(
                          top: 12,
                          left: 12,
                          right: 12,
                          child: Row(
                            children: [
                              const LiquidGlassPlayerPill(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.movie_filter_rounded, size: 17),
                                    SizedBox(width: 6),
                                    Text(
                                      'Zero-Readback Player Chrome',
                                      style: TextStyle(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () => setState(() {
                                  const steps = [1.0, 1.5, 2.0, 3.0, 4.0, 5.0];
                                  final idx = steps.indexOf(_mockSpeed);
                                  _mockSpeed =
                                      steps[(idx + 1) % steps.length];
                                }),
                                child: LiquidGlassMicroPill(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${_mockSpeed.toStringAsFixed(1)}x',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Docked panels
            if (canDock &&
                _showComments &&
                _commentsDock != LiquidGlassDockSide.none)
              LiquidGlassDockedPanel(
                title: 'Comments (Mock)',
                icon: Icons.chat_bubble_outline_rounded,
                side: _commentsDock,
                width: _commentsDockW,
                onWidthChanged: (w) => setState(() => _commentsDockW = w),
                onUndock: () =>
                    setState(() => _commentsDock = LiquidGlassDockSide.none),
                onClose: () => setState(() => _showComments = false),
                child: const _MockCommentsList(),
              ),
            if (canDock &&
                _showPlaylist &&
                _playlistDock != LiquidGlassDockSide.none)
              LiquidGlassDockedPanel(
                title: 'Episodes (Mock)',
                icon: Icons.playlist_play_rounded,
                side: _playlistDock,
                width: _playlistDockW,
                onWidthChanged: (w) => setState(() => _playlistDockW = w),
                onUndock: () =>
                    setState(() => _playlistDock = LiquidGlassDockSide.none),
                onClose: () => setState(() => _showPlaylist = false),
                child: const _MockEpisodesList(),
              ),
            // Edge-snap preview highlight
            if (_snapPreview != LiquidGlassDockSide.none)
              Positioned(
                left: _snapPreview == LiquidGlassDockSide.left ? 8 : null,
                right: _snapPreview == LiquidGlassDockSide.right ? 8 : null,
                top: 8,
                bottom: 8,
                width: 280,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.all(Radius.circular(20)),
                      color: cs.primary.withValues(alpha: 0.16),
                      border: Border.all(
                        color: cs.primary.withValues(alpha: 0.85),
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Chip(
                        label: Text(
                          _snapPreview == LiquidGlassDockSide.left
                              ? 'Release to dock left'
                              : 'Release to dock right',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            // Floating windows
            if (_showComments &&
                (!canDock || _commentsDock == LiquidGlassDockSide.none))
              LiquidGlassFloatingWindow(
                title: 'Comments (Mock)',
                icon: Icons.chat_bubble_outline_rounded,
                rect: _commentsRect,
                viewportSize: viewport,
                onRectChanged: (r) => setState(() => _commentsRect = r),
                onDockSideChanged: (s) => setState(() => _commentsDock = s),
                onSnapPreviewChanged: (s) => setState(() => _snapPreview = s),
                onClose: () => setState(() => _showComments = false),
                child: const _MockCommentsList(),
              ),
            if (_showPlaylist &&
                (!canDock || _playlistDock == LiquidGlassDockSide.none))
              LiquidGlassFloatingWindow(
                title: 'Episodes (Mock)',
                icon: Icons.playlist_play_rounded,
                rect: _playlistRect,
                viewportSize: viewport,
                onRectChanged: (r) => setState(() => _playlistRect = r),
                onDockSideChanged: (s) => setState(() => _playlistDock = s),
                onSnapPreviewChanged: (s) => setState(() => _snapPreview = s),
                onClose: () => setState(() => _showPlaylist = false),
                child: const _MockEpisodesList(),
              ),
            // Bottom Theater Quick Bar (with optional docked orb on left/right)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              left: leftDockW,
              right: rightDockW,
              bottom: 16,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_orbMode == 'bar_left' && barOrb != null) ...[
                      barOrb,
                      const SizedBox(width: 12),
                    ],
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(24),
                        ),
                        gradient: LinearGradient(
                          colors: isDark
                              ? [
                                  cs.surfaceContainerHigh.withValues(
                                    alpha: 0.90,
                                  ),
                                  cs.surfaceContainer.withValues(alpha: 0.84),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.94),
                                  cs.surfaceContainerLow.withValues(
                                    alpha: 0.88,
                                  ),
                                ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(
                            alpha: isDark ? 0.22 : 0.85,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.32 : 0.12,
                            ),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _QuickBarButton(
                              icon: Icons.chat_bubble_outline_rounded,
                              label: 'Comments',
                              active: _showComments,
                              onTap: () => setState(
                                () => _showComments = !_showComments,
                              ),
                            ),
                            _QuickBarButton(
                              icon: Icons.playlist_play_rounded,
                              label: 'Episodes',
                              active: _showPlaylist,
                              onTap: () => setState(
                                () => _showPlaylist = !_showPlaylist,
                              ),
                            ),
                            _QuickBarButton(
                              icon: Icons.control_camera_rounded,
                              label: _orbMode == 'floating'
                                  ? 'Orb: Float'
                                  : _orbMode == 'bar_left'
                                  ? 'Orb: Left'
                                  : 'Orb: Right',
                              active: _orbMode != 'floating',
                              onTap: () => setState(() {
                                _orbMode = switch (_orbMode) {
                                  'floating' => 'bar_left',
                                  'bar_left' => 'bar_right',
                                  _ => 'floating',
                                };
                              }),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_orbMode == 'bar_right' && barOrb != null) ...[
                      const SizedBox(width: 12),
                      barOrb,
                    ],
                  ],
                ),
              ),
            ),
            // Draggable / bar-controlled Quick Orb overlay
            TheaterQuickOrbOverlay(
              key: _orbKey,
              showFloatingOrb: _orbMode == 'floating',
              onExpandedChanged: (v) => setState(() => _orbExpanded = v),
              actions: [
                TheaterQuickAction(
                  label: _showComments ? 'Hide Comments' : 'Show Comments',
                  icon: Icons.chat_bubble_outline_rounded,
                  onTap: () => setState(() => _showComments = !_showComments),
                ),
                TheaterQuickAction(
                  label: _showPlaylist ? 'Hide Episodes' : 'Show Episodes',
                  icon: Icons.playlist_play_rounded,
                  onTap: () => setState(() => _showPlaylist = !_showPlaylist),
                ),
                TheaterQuickAction(
                  label: 'Float Orb',
                  icon: Icons.open_with_rounded,
                  onTap: () => setState(() => _orbMode = 'floating'),
                ),
                TheaterQuickAction(
                  label: 'Dock Orb Left',
                  icon: Icons.align_horizontal_left_rounded,
                  onTap: () => setState(() => _orbMode = 'bar_left'),
                ),
                TheaterQuickAction(
                  label: 'Dock Orb Right',
                  icon: Icons.align_horizontal_right_rounded,
                  onTap: () => setState(() => _orbMode = 'bar_right'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _QuickBarButton extends StatelessWidget {
  const _QuickBarButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(18)),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            color: active
                ? cs.primary.withValues(alpha: 0.18)
                : Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? cs.primary : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? cs.primary : cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MockCommentsList extends StatelessWidget {
  const _MockCommentsList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: 12,
      separatorBuilder: (_, _) => const Divider(height: 16),
      itemBuilder: (context, i) => ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(child: Text('U${i + 1}')),
        title: Text('Showcase Viewer #${i + 1}'),
        subtitle: Text(
          'Floating & side-docked glass panels with opaque surface adaptation (item ${i + 1}).',
        ),
      ),
    );
  }
}

class _MockEpisodesList extends StatelessWidget {
  const _MockEpisodesList();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 16,
      itemBuilder: (context, i) => ListTile(
        dense: true,
        leading: Icon(
          i == 0 ? Icons.play_arrow_rounded : Icons.video_library_outlined,
          size: 18,
        ),
        title: Text('Episode ${i + 1} · Demo Scene'),
      ),
    );
  }
}

/// Tab 3: Live Liquid Glass Optical Parameter Studio.
class _OpticsStudioDemo extends StatelessWidget {
  const _OpticsStudioDemo({
    required this.seedColor,
    required this.seeds,
    required this.onSelectSeed,
    required this.onToggleTheme,
  });

  final Color seedColor;
  final List<(String, Color)> seeds;
  final ValueChanged<Color> onSelectSeed;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<LiquidGlassConfig>(
      valueListenable: liquidGlassConfig,
      builder: (context, cfg, _) {
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.tonal(
                  onPressed: () =>
                      liquidGlassConfig.value = LiquidGlassConfig.defaults,
                  child: const Text('iOS 27 Clear Preset'),
                ),
                FilledButton.tonal(
                  onPressed: () =>
                      liquidGlassConfig.value = LiquidGlassConfig.ios27Regular,
                  child: const Text('iOS 27 Regular Preset'),
                ),
                OutlinedButton.icon(
                  onPressed: onToggleTheme,
                  icon: const Icon(Icons.brightness_6_rounded, size: 18),
                  label: const Text('Toggle Light / Dark'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (name, color) in seeds)
                  ChoiceChip(
                    avatar: CircleAvatar(backgroundColor: color, radius: 7),
                    label: Text(name),
                    selected: seedColor == color,
                    onSelected: (_) => onSelectSeed(color),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            _SliderTile(
              label: 'Frost (Blur)',
              value: cfg.frost,
              min: 0,
              max: 24,
              onChanged: (v) =>
                  liquidGlassConfig.value = cfg.copyWith(frost: v),
            ),
            _SliderTile(
              label: 'Refraction Height',
              value: cfg.refractionHeight,
              min: 4,
              max: 40,
              onChanged: (v) =>
                  liquidGlassConfig.value = cfg.copyWith(refractionHeight: v),
            ),
            _SliderTile(
              label: 'Refraction Amount',
              value: cfg.refractionAmount,
              min: 0,
              max: 60,
              onChanged: (v) =>
                  liquidGlassConfig.value = cfg.copyWith(refractionAmount: v),
            ),
            _SliderTile(
              label: 'Chromatic Dispersion',
              value: cfg.dispersion,
              min: 0,
              max: 1,
              onChanged: (v) =>
                  liquidGlassConfig.value = cfg.copyWith(dispersion: v),
            ),
            _SliderTile(
              label: 'Specular Highlight',
              value: cfg.highlight,
              min: 0,
              max: 1,
              onChanged: (v) =>
                  liquidGlassConfig.value = cfg.copyWith(highlight: v),
            ),
            _SliderTile(
              label: 'Tint Amount',
              value: cfg.tintAmount,
              min: 0,
              max: 1,
              onChanged: (v) =>
                  liquidGlassConfig.value = cfg.copyWith(tintAmount: v),
            ),
          ],
        );
      },
    );
  }
}

class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 168, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(
            value.toStringAsFixed(2),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
