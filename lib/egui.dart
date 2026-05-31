/// egui — Flutter widget kit mirroring Rust egui's immediate-mode UI style.
///
/// Provides compact, dark-mode-first widgets using Catppuccin palettes.
/// All widgets bypass Material Design entirely.
///
/// ## Quick start
///
/// ```dart
/// EguiScope(
///   palette: EguiPalette.macchiato,
///   child: EguiWindow(
///     title: 'Inspector',
///     child: Padding(
///       padding: EdgeInsets.all(8),
///       child: Column(
///         children: [
///           EguiButton(label: 'Spawn', onPressed: () {}),
///           EguiSlider(
///             label: 'Opacity',
///             value: opacity,
///             min: 0, max: 1,
///             valueLabel: '${(opacity * 100).round()}%',
///             onChanged: (v) => setState(() => opacity = v),
///           ),
///           EguiCheckbox(
///             label: 'Cast Shadows',
///             value: shadows,
///             onChanged: (v) => setState(() => shadows = v),
///           ),
///         ],
///       ),
///     ),
///   ),
/// )
/// ```
///
/// ## Palettes
///
/// Four built-in Catppuccin flavors: [EguiPalette.latte] (light),
/// [EguiPalette.frappe], [EguiPalette.macchiato], [EguiPalette.mocha] (darkest).
///
/// Switch at runtime by changing [EguiScope.palette].
///
/// ## Widgets
///
/// ### Input
/// | Widget | Purpose |
/// |---|---|
/// | [EguiButton] | Push button, optional toggled/latched state |
/// | [EguiCheckbox] | Boolean checkbox |
/// | [EguiToggle] | Sliding on/off switch for feature flags |
/// | [EguiRadio] | Single radio button (pair with others manually) |
/// | [EguiRadioGroup] | Self-contained mutually-exclusive radio list |
/// | [EguiSlider] | Float range slider with formatted value label |
/// | [EguiDragValue] | Drag-to-change float, click to type (Blender-style) |
/// | [EguiNumberInput] | Integer spinner with explicit − / + buttons |
/// | [EguiVec2] | Two drag-value fields (X Y) on one row |
/// | [EguiVec3] | Three drag-value fields (X Y Z) on one row |
/// | [EguiCombo] | Labeled dropdown with optional prev/next arrows |
/// | [EguiTextField] | Single-line text input |
/// | [EguiColorPicker] | Inline expandable HSV color picker |
///
/// ### Display
/// | Widget | Purpose |
/// |---|---|
/// | [EguiLabel] | Plain or muted text label; `.row` for key/value pairs |
/// | [EguiStatusText] | Muted status info at reduced opacity |
/// | [EguiProgressBar] | Read-only labeled progress bar |
/// | [EguiSparkline] | Inline mini line chart for rolling time-series data |
/// | [EguiSeparator] | Thin horizontal divider, optional centered label |
///
/// ### Layout
/// | Widget | Purpose |
/// |---|---|
/// | [EguiSection] | Collapsible labeled section inside a pane |
/// | [EguiTabBar] | Tab strip that switches between content panels |
/// | [EguiTree] | Collapsible scene-hierarchy tree |
/// | [EguiTreeNode] | Single node inside [EguiTree] |
/// | [EguiPane] | Collapsible titled panel for use in [EguiColumn] |
/// | [EguiColumn] | Vertically stacked, optionally draggable pane group |
/// | [EguiPanel] | Bare floating panel — background, border, shadow only |
/// | [EguiWindow] | Floating window with title bar, collapsible, draggable, and resizable |
/// | [EguiDockLayout] | Full-screen docking layout with top/bottom/left/right panels |
/// | [EguiTopPanel] | Configuration for a top-docked bar in [EguiDockLayout] |
/// | [EguiBottomPanel] | Configuration for a bottom-docked bar in [EguiDockLayout] |
/// | [EguiLeftPanel] | Configuration for a left-docked sidebar in [EguiDockLayout] |
/// | [EguiRightPanel] | Configuration for a right-docked sidebar in [EguiDockLayout] |
///
/// ### Theme
/// | Widget | Purpose |
/// |---|---|
/// | [EguiScope] | Provides the active [EguiPalette] to its subtree |
/// | [EguiPalette] | Color + font palette (four Catppuccin built-ins) |
/// | [EguiThemeChooser] | Toggle-button row for switching built-in palettes |

library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// The bitmap-style font used by all egui widgets.
const kEgFontFamily = 'Proggy';

/// Default font size used throughout the widget kit.
const kEgFontSize = 10.5;

/// Direction for [_TriArrow].
enum _TriDir { down, right, left }

/// A pixel-exact drawn triangle arrow — replaces font-based ▼ ▶ ‹ › glyphs
/// so positioning never depends on font ascent/descent metrics.
class _TriArrow extends StatelessWidget {
  const _TriArrow({required this.direction, required this.color});
  final _TriDir direction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDown = direction == _TriDir.down;
    return CustomPaint(
      size: isDown ? const Size(6, 4) : const Size(4, 6),
      painter: _TriPainter(direction: direction, color: color),
    );
  }
}

class _TriPainter extends CustomPainter {
  const _TriPainter({required this.direction, required this.color});
  final _TriDir direction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path();
    switch (direction) {
      case _TriDir.down:
        path.moveTo(0, 0);
        path.lineTo(size.width, 0);
        path.lineTo(size.width / 2, size.height);
      case _TriDir.right:
        path.moveTo(0, 0);
        path.lineTo(size.width, size.height / 2);
        path.lineTo(0, size.height);
      case _TriDir.left:
        path.moveTo(size.width, 0);
        path.lineTo(0, size.height / 2);
        path.lineTo(size.width, size.height);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_TriPainter old) =>
      old.color != color || old.direction != direction;
}

Widget _withTooltip(String? tooltip, Widget child) =>
    tooltip != null ? _EguiTooltip(message: tooltip, child: child) : child;

class _EguiTooltip extends StatefulWidget {
  const _EguiTooltip({required this.message, required this.child});
  final String message;
  final Widget child;
  @override
  State<_EguiTooltip> createState() => _EguiTooltipState();
}

class _EguiTooltipState extends State<_EguiTooltip> {
  OverlayEntry? _entry;
  Timer? _timer;

  void _onEnter(PointerEnterEvent _) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), _show);
  }

  void _onExit(PointerExitEvent _) {
    _timer?.cancel();
    _hide();
  }

  void _show() {
    if (!mounted || _entry != null) return;
    final palette = EguiScope.of(context);
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final triggerRect = box.localToGlobal(Offset.zero) & box.size;
    final screenSize = MediaQuery.of(context).size;
    _entry = OverlayEntry(
      builder: (_) => _TooltipOverlay(
        triggerRect: triggerRect,
        screenSize: screenSize,
        palette: palette,
        message: widget.message,
      ),
    );
    Overlay.of(context).insert(_entry!);
  }

  void _hide() {
    _entry?.remove();
    _entry = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(onEnter: _onEnter, onExit: _onExit, child: widget.child);
  }
}

class _TooltipOverlay extends StatefulWidget {
  const _TooltipOverlay({
    required this.triggerRect,
    required this.screenSize,
    required this.palette,
    required this.message,
  });
  final Rect triggerRect;
  final Size screenSize;
  final EguiPalette palette;
  final String message;
  @override
  State<_TooltipOverlay> createState() => _TooltipOverlayState();
}

class _TooltipOverlayState extends State<_TooltipOverlay> {
  final _measureKey = GlobalKey();
  Offset? _pos;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(_measure);
  }

  void _measure(_) {
    if (!mounted) return;
    final box = _measureKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final size = box.size;
    final t = widget.triggerRect;
    final s = widget.screenSize;
    // Prefer above; flip below if too close to top edge.
    double top = t.top - size.height - 4;
    if (top < 8) top = t.bottom + 4;
    // Center horizontally on trigger, clamp to screen edges.
    double left = t.center.dx - size.width / 2;
    final maxLeft = math.max(8.0, s.width - size.width - 8);
    left = left.clamp(8.0, maxLeft);
    setState(() => _pos = Offset(left, top));
  }

  @override
  Widget build(BuildContext context) {
    final content = EguiScope(
      palette: widget.palette,
      child: _TooltipBox(message: widget.message),
    );
    // Frame 1: render invisible at origin to measure size.
    if (_pos == null) {
      return Positioned(
        left: 0,
        top: 0,
        child: Opacity(
          opacity: 0,
          child: Material(
            color: Colors.transparent,
            child: KeyedSubtree(key: _measureKey, child: content),
          ),
        ),
      );
    }
    // Frame 2: render at computed position.
    return Positioned(
      left: _pos!.dx,
      top: _pos!.dy,
      child: IgnorePointer(
        child: Material(color: Colors.transparent, child: content),
      ),
    );
  }
}

class _TooltipBox extends StatelessWidget {
  const _TooltipBox({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.panelBg.withAlpha(0xFF),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: p.border),
        boxShadow: p.shadows
            ? const [
                BoxShadow(
                  color: Color(0x88000000),
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Text(message, style: p.subSt),
        ),
      ),
    );
  }
}

/// Complete color palette for one egui theme flavor.
///
/// Use the built-in Catppuccin constants ([latte], [frappe], [macchiato],
/// [mocha]) or construct a fully custom one.
class EguiPalette {
  const EguiPalette({
    required this.name,
    required this.panelBg,
    required this.widgetBg,
    required this.widgetHov,
    required this.widgetPrs,
    required this.sliderFill,
    required this.sliderHov,
    required this.text,
    required this.subText,
    required this.border,
    required this.borderHov,
    required this.separator,
    required this.heading,
    this.fontFamily = kEgFontFamily,
    this.fontSize = kEgFontSize,
    this.accentText,
    this.shadows = true,
  });

  final String name;

  /// Font family used for all egui text in this palette.
  final String fontFamily;

  /// Base font size for this palette.
  final double fontSize;

  /// Window / panel background (usually slightly transparent).
  final Color panelBg;

  /// Resting background for buttons, sliders, combos.
  final Color widgetBg;

  /// Hovered state background.
  final Color widgetHov;

  /// Pressed state background.
  final Color widgetPrs;

  /// Slider fill / toggled-button accent.
  final Color sliderFill;

  /// Hovered slider fill.
  final Color sliderHov;

  /// Primary text color.
  final Color text;

  /// Muted / secondary text color.
  final Color subText;

  /// Resting border color.
  final Color border;

  /// Hovered border color.
  final Color borderHov;

  /// Separator / divider line color.
  final Color separator;

  /// Section heading and accent color.
  final Color heading;

  /// Text color for content rendered ON TOP of [sliderFill] (e.g. toggled buttons).
  /// Null means use [text]. Set to white for light themes where [sliderFill] is dark.
  final Color? accentText;

  /// Whether windows and panels cast a drop shadow. Set to `false` for a flat look.
  final bool shadows;

  /// Resolved text color to use on the fill/accent background.
  Color get onAccent => accentText ?? text;

  /// Default text style for this palette.
  TextStyle get textSt => TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize,
    color: text,
    height: 1.1,
    leadingDistribution: TextLeadingDistribution.even,
    decoration: TextDecoration.none,
  );

  /// Muted text style for labels and secondary info.
  TextStyle get subSt => TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize,
    color: subText,
    height: 1.1,
    leadingDistribution: TextLeadingDistribution.even,
    decoration: TextDecoration.none,
  );

  /// Standard row height for interactive widgets — scales with font size.
  /// At kEgFontSize (10.5) this equals exactly 17.
  double get rowHeight => fontSize + 6.5;

  /// Square size of the checkbox indicator.
  double get checkSize => fontSize + 2.5;

  /// Font size for small indicator arrows (▼ ▶ ‹ ›).
  /// Anchored at kEgFontSize so arrows never inflate with larger font choices.
  double get arrowFontSize => fontSize.clamp(0, kEgFontSize);

  /// Returns a copy of this palette with a different font family and optional size.
  EguiPalette withFont(String family, {double? fontSize}) => EguiPalette(
    name: name,
    panelBg: panelBg,
    widgetBg: widgetBg,
    widgetHov: widgetHov,
    widgetPrs: widgetPrs,
    sliderFill: sliderFill,
    sliderHov: sliderHov,
    text: text,
    subText: subText,
    border: border,
    borderHov: borderHov,
    separator: separator,
    heading: heading,
    fontFamily: family,
    fontSize: fontSize ?? this.fontSize,
    accentText: accentText,
    shadows: shadows,
  );

  static const latte = EguiPalette(
    name: 'Latte',
    panelBg: Color(0xEFe6e9ef),
    widgetBg: Color(0xFFccd0da),
    widgetHov: Color(0xFFbcc0cc),
    widgetPrs: Color(0xFFd5d8e0),
    sliderFill: Color(0xFF5B7FD4),
    sliderHov: Color(0xFF7096E0),
    text: Color(0xFF4c4f69),
    subText: Color(0xFF6c6f85),
    border: Color(0xFFacb0be),
    borderHov: Color(0xFF7c7f93),
    separator: Color(0xFFccd0da),
    heading: Color(0xFF7287fd),
    accentText: Color(0xFFFFFFFF),
  );

  static const frappe = EguiPalette(
    name: 'Frappé',
    panelBg: Color(0xEF292c3c),
    widgetBg: Color(0xFF414559),
    widgetHov: Color(0xFF51576d),
    widgetPrs: Color(0xFF353849),
    sliderFill: Color(0xFF8caaee),
    sliderHov: Color(0xFF99d1db),
    text: Color(0xFFc6d0f5),
    subText: Color(0xFFa5adce),
    border: Color(0xFF51576d),
    borderHov: Color(0xFF838ba7),
    separator: Color(0xFF2a2d3c),
    heading: Color(0xFFbabbf1),
    accentText: Color(0xFF292c3c),
  );

  static const macchiato = EguiPalette(
    name: 'Macchiato',
    panelBg: Color(0xEF1e2030),
    widgetBg: Color(0xFF363a4f),
    widgetHov: Color(0xFF494d64),
    widgetPrs: Color(0xFF2d3147),
    sliderFill: Color(0xFF8aadf4),
    sliderHov: Color(0xFF91d7e3),
    text: Color(0xFFcad3f5),
    subText: Color(0xFFa5adcb),
    border: Color(0xFF494d64),
    borderHov: Color(0xFF8087a2),
    separator: Color(0xFF2d3147),
    heading: Color(0xFFb7bdf8),
    accentText: Color(0xFF1e2030),
  );

  static const mocha = EguiPalette(
    name: 'Mocha',
    panelBg: Color(0xEF181825),
    widgetBg: Color(0xFF313244),
    widgetHov: Color(0xFF45475a),
    widgetPrs: Color(0xFF28283a),
    sliderFill: Color(0xFF89b4fa),
    sliderHov: Color(0xFF89dceb),
    text: Color(0xFFcdd6f4),
    subText: Color(0xFFa6adc8),
    border: Color(0xFF45475a),
    borderHov: Color(0xFF7f849c),
    separator: Color(0xFF28283a),
    heading: Color(0xFFb4befe),
    accentText: Color(0xFF181825),
  );

  /// All built-in palette flavors in light → dark order.
  static const values = [latte, frappe, macchiato, mocha];
}

/// Provides an [EguiPalette] to all egui widgets in the subtree.
///
/// Wrap your root widget (or any sub-tree) with [EguiScope] and change
/// [palette] at runtime for instant live theming.
///
/// ```dart
/// EguiScope(
///   palette: _palette,
///   child: MyHud(),
/// )
/// ```
class EguiScope extends StatelessWidget {
  const EguiScope({super.key, required this.palette, required this.child});

  final EguiPalette palette;
  final Widget child;

  /// Returns the nearest [EguiPalette] up the tree.
  /// Falls back to [EguiPalette.macchiato] if no scope is found.
  static EguiPalette of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_EguiInheritedScope>()
          ?.palette ??
      EguiPalette.macchiato;

  @override
  Widget build(BuildContext context) {
    return _EguiInheritedScope(
      palette: palette,
      // Reset DefaultTextStyle so Material underlines / colours never bleed in.
      child: DefaultTextStyle(style: palette.textSt, child: child),
    );
  }
}

class _EguiInheritedScope extends InheritedWidget {
  const _EguiInheritedScope({required this.palette, required super.child});

  final EguiPalette palette;

  @override
  bool updateShouldNotify(_EguiInheritedScope old) => palette != old.palette;
}

/// A compact egui-style push button.
///
/// Set [toggled] to `true` for a latched / active-state appearance using the
/// palette's accent color.
///
/// ```dart
/// EguiButton(label: 'Spawn', onPressed: _spawn)
///
/// // Latched active state:
/// EguiButton(label: 'Record', toggled: _recording, onPressed: _toggleRecord)
/// ```
class EguiButton extends StatefulWidget {
  const EguiButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.toggled = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback onPressed;

  /// When `true` the button renders with the slider-fill accent color,
  /// signalling an active / latched state.
  final bool toggled;
  final String? tooltip;

  @override
  State<EguiButton> createState() => _EguiButtonState();
}

class _EguiButtonState extends State<EguiButton> {
  final ValueNotifier<bool> _hov = ValueNotifier(false);
  final ValueNotifier<bool> _prs = ValueNotifier(false);

  @override
  void dispose() {
    _hov.dispose();
    _prs.dispose();
    super.dispose();
  }

  Color _bg(EguiPalette p, bool hov, bool prs) {
    if (widget.toggled) return hov ? p.sliderHov : p.sliderFill;
    if (prs) return p.widgetPrs;
    if (hov) return p.widgetHov;
    return p.widgetBg;
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    return _withTooltip(
      widget.tooltip,
      MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => _hov.value = true,
        onExit: (_) {
          _hov.value = false;
          _prs.value = false;
        },
        child: GestureDetector(
          onTapDown: (_) => _prs.value = true,
          onTapUp: (_) {
            _prs.value = false;
            widget.onPressed();
          },
          onTapCancel: () => _prs.value = false,
          child: ListenableBuilder(
            listenable: Listenable.merge([_hov, _prs]),
            builder: (context, _) {
              final hov = _hov.value;
              final prs = _prs.value;
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: _bg(p, hov, prs),
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(
                    color: (hov || prs) ? p.borderHov : p.border,
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  child: Text(
                    widget.label,
                    style: widget.toggled
                        ? p.textSt.copyWith(color: p.onAccent)
                        : p.textSt,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A compact drag-to-change slider showing a label and a formatted value.
///
/// The left half is the label, the right half is the draggable track.
/// Drag anywhere on the track or use [onChanged] to update [value].
///
/// ```dart
/// EguiSlider(
///   label: 'Opacity',
///   value: _opacity,
///   min: 0, max: 1,
///   valueLabel: '${(_opacity * 100).round()}%',
///   onChanged: (v) => setState(() => _opacity = v),
/// )
/// ```
class EguiSlider extends StatefulWidget {
  const EguiSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.valueLabel,
    required this.onChanged,
    this.tooltip,
  });

  final String label;
  final double value;
  final double min;
  final double max;

  /// Formatted string shown centered on the track (e.g. `'0.75'` or `'75%'`).
  final String valueLabel;

  final ValueChanged<double> onChanged;
  final String? tooltip;

  @override
  State<EguiSlider> createState() => _EguiSliderState();
}

class _EguiSliderState extends State<EguiSlider> {
  final ValueNotifier<bool> _hov = ValueNotifier(false);
  double _trackW = 1;

  @override
  void dispose() {
    _hov.dispose();
    super.dispose();
  }

  void _applyX(double localX) {
    final t = (localX / _trackW).clamp(0.0, 1.0);
    widget.onChanged(widget.min + t * (widget.max - widget.min));
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final t = ((widget.value - widget.min) / (widget.max - widget.min)).clamp(
      0.0,
      1.0,
    );

    return _withTooltip(
      widget.tooltip,
      Row(
        children: [
          Expanded(
            child: Text(
              widget.label,
              style: p.subSt,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          Expanded(
            child: MouseRegion(
              cursor: SystemMouseCursors.resizeLeftRight,
              onEnter: (_) => _hov.value = true,
              onExit: (_) => _hov.value = false,
              child: GestureDetector(
                onPanDown: (d) => _applyX(d.localPosition.dx),
                onPanUpdate: (d) => _applyX(d.localPosition.dx),
                child: ListenableBuilder(
                  listenable: _hov,
                  builder: (context, _) => LayoutBuilder(
                    builder: (ctx, box) {
                      _trackW = box.maxWidth;
                      final hov = _hov.value;
                      return SizedBox(
                        height: p.rowHeight,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: hov ? p.widgetHov : p.widgetBg,
                                  borderRadius: BorderRadius.circular(2),
                                  border: Border.all(
                                    color: hov ? p.borderHov : p.border,
                                    width: 1,
                                  ),
                                ),
                              ),
                            ),
                            if (t > 0)
                              Positioned(
                                left: 1,
                                top: 1,
                                bottom: 1,
                                width: ((box.maxWidth - 2) * t).clamp(
                                  0,
                                  box.maxWidth - 2,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: hov ? p.sliderHov : p.sliderFill,
                                    borderRadius: BorderRadius.circular(1),
                                  ),
                                ),
                              ),
                            Center(
                              child: Text(widget.valueLabel, style: p.textSt),
                            ),
                          ],
                        ),
                      );
                    },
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

/// An inline number field that changes by dragging left/right.
///
/// Drag to adjust. Click to type a value directly. Behaves like Blender's
/// number fields — no track bar, just the number itself.
///
/// ```dart
/// EguiDragValue(label: 'X', value: _x, speed: 0.1, onChanged: (v) => setState(() => _x = v))
/// EguiDragValue(value: _angle, speed: 1, suffix: '°', min: -180, max: 180, onChanged: ...)
/// ```
class EguiDragValue extends StatefulWidget {
  const EguiDragValue({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.min = double.negativeInfinity,
    this.max = double.infinity,
    this.speed = 1.0,
    this.format,
    this.suffix,
    this.tooltip,
  });

  final String? label;
  final double value;
  final ValueChanged<double> onChanged;

  /// Lower bound. Defaults to unconstrained.
  final double min;

  /// Upper bound. Defaults to unconstrained.
  final double max;

  /// Units changed per pixel of horizontal drag.
  final double speed;

  /// Custom formatter. Defaults to 2 decimal places.
  final String Function(double)? format;

  /// Optional suffix appended after the number, e.g. `'°'` or `' m/s'`.
  final String? suffix;
  final String? tooltip;

  @override
  State<EguiDragValue> createState() => _EguiDragValueState();
}

class _EguiDragValueState extends State<EguiDragValue> {
  bool _hov = false;
  bool _dragging = false;
  bool _editing = false;
  late final FocusNode _focus;
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _focus = FocusNode();
    _ctrl = TextEditingController();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) _commitEdit();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  String _fmt(double v) =>
      widget.format != null ? widget.format!(v) : v.toStringAsFixed(2);

  void _enterEdit() {
    _ctrl.text = _fmt(widget.value);
    _ctrl.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _ctrl.text.length,
    );
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _commitEdit() {
    final parsed = double.tryParse(_ctrl.text);
    if (parsed != null) {
      widget.onChanged(parsed.clamp(widget.min, widget.max));
    }
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final display = '${_fmt(widget.value)}${widget.suffix ?? ''}';

    final field = MouseRegion(
      cursor: _editing
          ? SystemMouseCursors.text
          : SystemMouseCursors.resizeLeftRight,
      onEnter: (_) => setState(() => _hov = true),
      onExit: (_) => setState(() => _hov = false),
      child: GestureDetector(
        onTap: _enterEdit,
        onPanStart: (_) => setState(() => _dragging = true),
        onPanUpdate: (d) {
          if (_editing) return;
          final newVal = (widget.value + d.delta.dx * widget.speed).clamp(
            widget.min,
            widget.max,
          );
          widget.onChanged(newVal);
        },
        onPanEnd: (_) => setState(() => _dragging = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 40),
          height: p.rowHeight,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: _dragging
                ? p.widgetPrs
                : _hov
                ? p.widgetHov
                : p.widgetBg,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(
              color: _editing
                  ? p.sliderFill
                  : _hov
                  ? p.borderHov
                  : p.border,
              width: 1,
            ),
          ),
          child: _editing
              ? EditableText(
                  controller: _ctrl,
                  focusNode: _focus,
                  style: p.textSt,
                  cursorColor: p.sliderFill,
                  backgroundCursorColor: Colors.transparent,
                  cursorWidth: 1,
                  cursorHeight: p.fontSize,
                  onSubmitted: (_) => _commitEdit(),
                )
              : Text(display, style: p.textSt),
        ),
      ),
    );

    if (widget.label != null) {
      return _withTooltip(
        widget.tooltip,
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label!,
                style: p.subSt,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(child: field),
          ],
        ),
      );
    }

    return _withTooltip(widget.tooltip, field);
  }
}

/// An integer spinner with explicit − and + step buttons.
///
/// Use this for discrete quantities (counts, indices, frame numbers) where
/// button-driven stepping is clearer than [EguiDragValue]'s drag-to-scrub.
///
/// ```dart
/// EguiNumberInput(
///   label: 'Samples',
///   value: _samples,
///   min: 1, max: 256,
///   onChanged: (v) => setState(() => _samples = v),
/// )
/// ```
class EguiNumberInput extends StatelessWidget {
  const EguiNumberInput({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.step = 1,
    this.min,
    this.max,
    this.tooltip,
  });

  final String? label;
  final int value;
  final ValueChanged<int> onChanged;
  final int step;
  final int? min;
  final int? max;
  final String? tooltip;

  void _dec() {
    final v = value - step;
    onChanged(min != null ? v.clamp(min!, max ?? v) : v);
  }

  void _inc() {
    final v = value + step;
    onChanged(max != null ? v.clamp(min ?? v, max!) : v);
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final canDec = min == null || value > min!;
    final canInc = max == null || value < max!;

    final field = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepBtn(
          label: '−',
          enabled: canDec,
          onTap: _dec,
          side: _StepSide.left,
        ),
        Container(
          width: 44,
          height: p.rowHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.widgetBg,
            border: Border.symmetric(horizontal: BorderSide(color: p.border)),
          ),
          child: Text(value.toString(), style: p.textSt),
        ),
        _StepBtn(
          label: '+',
          enabled: canInc,
          onTap: _inc,
          side: _StepSide.right,
        ),
      ],
    );

    if (label != null) {
      return _withTooltip(
        tooltip,
        Row(
          children: [
            Expanded(
              child: Text(
                label!,
                style: p.subSt,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            field,
          ],
        ),
      );
    }
    return _withTooltip(tooltip, field);
  }
}

enum _StepSide { left, right }

class _StepBtn extends StatefulWidget {
  const _StepBtn({
    required this.label,
    required this.enabled,
    required this.onTap,
    required this.side,
  });
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final _StepSide side;
  @override
  State<_StepBtn> createState() => _StepBtnState();
}

class _StepBtnState extends State<_StepBtn> {
  bool _hov = false;
  bool _prs = false;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final active = widget.enabled;
    final Color bg = !active
        ? p.widgetBg
        : _prs
        ? p.widgetPrs
        : _hov
        ? p.widgetHov
        : p.widgetBg;
    final radius = widget.side == _StepSide.left
        ? const BorderRadius.horizontal(left: Radius.circular(2))
        : const BorderRadius.horizontal(right: Radius.circular(2));

    return MouseRegion(
      cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hov = true),
      onExit: (_) => setState(() {
        _hov = false;
        _prs = false;
      }),
      child: GestureDetector(
        onTapDown: active ? (_) => setState(() => _prs = true) : null,
        onTapUp: active
            ? (_) {
                setState(() => _prs = false);
                widget.onTap();
              }
            : null,
        onTapCancel: () => setState(() => _prs = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 40),
          width: 22,
          height: p.rowHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            border: Border.all(
              color: (_hov && active) ? p.borderHov : p.border,
            ),
          ),
          child: Text(
            widget.label,
            style: p.textSt.copyWith(color: active ? p.text : p.subText),
          ),
        ),
      ),
    );
  }
}

/// Three drag-value fields (X Y Z) on a single row.
///
/// ```dart
/// EguiVec3(
///   label: 'Position',
///   x: _x, y: _y, z: _z,
///   speed: 0.05,
///   format: (v) => v.toStringAsFixed(2),
///   onChanged: (x, y, z) => setState(() { _x = x; _y = y; _z = z; }),
/// )
/// ```
class EguiVec3 extends StatelessWidget {
  const EguiVec3({
    super.key,
    this.label,
    required this.x,
    required this.y,
    required this.z,
    required this.onChanged,
    this.min = double.negativeInfinity,
    this.max = double.infinity,
    this.speed = 1.0,
    this.format,
    this.suffix,
    this.tooltip,
  });

  final String? label;
  final double x, y, z;
  final void Function(double x, double y, double z) onChanged;
  final double min, max, speed;
  final String Function(double)? format;
  final String? suffix;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final fields = Row(
      children: [
        Expanded(
          child: _VecCell(
            axis: 'X',
            value: x,
            speed: speed,
            min: min,
            max: max,
            format: format,
            suffix: suffix,
            onChanged: (v) => onChanged(v, y, z),
          ),
        ),
        const SizedBox(width: 2),
        Expanded(
          child: _VecCell(
            axis: 'Y',
            value: y,
            speed: speed,
            min: min,
            max: max,
            format: format,
            suffix: suffix,
            onChanged: (v) => onChanged(x, v, z),
          ),
        ),
        const SizedBox(width: 2),
        Expanded(
          child: _VecCell(
            axis: 'Z',
            value: z,
            speed: speed,
            min: min,
            max: max,
            format: format,
            suffix: suffix,
            onChanged: (v) => onChanged(x, y, v),
          ),
        ),
      ],
    );
    if (label != null) {
      return _withTooltip(
        tooltip,
        Row(
          children: [
            Expanded(
              child: Text(
                label!,
                style: p.subSt,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(child: fields),
          ],
        ),
      );
    }
    return _withTooltip(tooltip, fields);
  }
}

/// Two drag-value fields (X Y) on a single row.
///
/// ```dart
/// EguiVec2(
///   label: 'UV',
///   x: _u, y: _v,
///   speed: 0.01,
///   format: (v) => v.toStringAsFixed(3),
///   onChanged: (x, y) => setState(() { _u = x; _v = y; }),
/// )
/// ```
class EguiVec2 extends StatelessWidget {
  const EguiVec2({
    super.key,
    this.label,
    required this.x,
    required this.y,
    required this.onChanged,
    this.min = double.negativeInfinity,
    this.max = double.infinity,
    this.speed = 1.0,
    this.format,
    this.suffix,
    this.tooltip,
  });

  final String? label;
  final double x, y;
  final void Function(double x, double y) onChanged;
  final double min, max, speed;
  final String Function(double)? format;
  final String? suffix;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final fields = Row(
      children: [
        Expanded(
          child: _VecCell(
            axis: 'X',
            value: x,
            speed: speed,
            min: min,
            max: max,
            format: format,
            suffix: suffix,
            onChanged: (v) => onChanged(v, y),
          ),
        ),
        const SizedBox(width: 2),
        Expanded(
          child: _VecCell(
            axis: 'Y',
            value: y,
            speed: speed,
            min: min,
            max: max,
            format: format,
            suffix: suffix,
            onChanged: (v) => onChanged(x, v),
          ),
        ),
      ],
    );
    if (label != null) {
      return _withTooltip(
        tooltip,
        Row(
          children: [
            Expanded(
              child: Text(
                label!,
                style: p.subSt,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(child: fields),
          ],
        ),
      );
    }
    return _withTooltip(tooltip, fields);
  }
}

class _VecCell extends StatefulWidget {
  const _VecCell({
    required this.axis,
    required this.value,
    required this.onChanged,
    this.min = double.negativeInfinity,
    this.max = double.infinity,
    this.speed = 1.0,
    this.format,
    this.suffix,
  });

  final String axis;
  final double value;
  final ValueChanged<double> onChanged;
  final double min, max, speed;
  final String Function(double)? format;
  final String? suffix;

  @override
  State<_VecCell> createState() => _VecCellState();
}

class _VecCellState extends State<_VecCell> {
  bool _hov = false;
  bool _dragging = false;
  bool _editing = false;
  late final FocusNode _focus;
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _focus = FocusNode();
    _ctrl = TextEditingController();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) _commitEdit();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  String _fmt(double v) =>
      widget.format != null ? widget.format!(v) : v.toStringAsFixed(2);

  void _enterEdit() {
    _ctrl.text = _fmt(widget.value);
    _ctrl.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _ctrl.text.length,
    );
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _commitEdit() {
    final parsed = double.tryParse(_ctrl.text);
    if (parsed != null) {
      widget.onChanged(parsed.clamp(widget.min, widget.max));
    }
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);

    return MouseRegion(
      cursor: _editing
          ? SystemMouseCursors.text
          : SystemMouseCursors.resizeLeftRight,
      onEnter: (_) => setState(() => _hov = true),
      onExit: (_) => setState(() => _hov = false),
      child: GestureDetector(
        onTap: _enterEdit,
        onPanStart: (_) => setState(() => _dragging = true),
        onPanUpdate: (d) {
          if (_editing) return;
          widget.onChanged(
            (widget.value + d.delta.dx * widget.speed).clamp(
              widget.min,
              widget.max,
            ),
          );
        },
        onPanEnd: (_) => setState(() => _dragging = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 40),
          height: p.rowHeight,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: _dragging
                ? p.widgetPrs
                : _hov
                ? p.widgetHov
                : p.widgetBg,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(
              color: _editing
                  ? p.sliderFill
                  : _hov
                  ? p.borderHov
                  : p.border,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Text(widget.axis, style: p.subSt),
              const SizedBox(width: 3),
              Expanded(
                child: _editing
                    ? EditableText(
                        controller: _ctrl,
                        focusNode: _focus,
                        style: p.textSt,
                        cursorColor: p.sliderFill,
                        backgroundCursorColor: Colors.transparent,
                        cursorWidth: 1,
                        cursorHeight: p.fontSize,
                        onSubmitted: (_) => _commitEdit(),
                      )
                    : Text(
                        '${_fmt(widget.value)}${widget.suffix ?? ''}',
                        style: p.textSt,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A read-only progress bar.
///
/// [value] must be in the range 0.0–1.0.
/// Optional [label] on the left (same split as [EguiSlider]).
/// Optional [valueLabel] centered on the bar.
///
/// ```dart
/// EguiProgressBar(label: 'VRAM', value: 0.72, valueLabel: '72 %')
/// EguiProgressBar(value: _loadProgress)
/// ```
class EguiProgressBar extends StatelessWidget {
  const EguiProgressBar({
    super.key,
    this.label,
    required this.value,
    this.valueLabel,
    this.color,
    this.tooltip,
  });

  /// Optional left-side label (same layout as [EguiSlider]).
  final String? label;

  /// Fill fraction, clamped to 0.0–1.0.
  final double value;

  /// Text shown centered on the bar. Defaults to nothing.
  final String? valueLabel;

  /// Override the fill color. Defaults to [EguiPalette.sliderFill].
  final Color? color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final t = value.clamp(0.0, 1.0);
    final fill = color ?? p.sliderFill;

    final bar = LayoutBuilder(
      builder: (ctx, box) {
        return SizedBox(
          height: p.rowHeight,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.widgetBg,
                    borderRadius: BorderRadius.circular(2),
                    border: Border.all(color: p.border, width: 1),
                  ),
                ),
              ),
              if (t > 0)
                Positioned(
                  left: 1,
                  top: 1,
                  bottom: 1,
                  width: ((box.maxWidth - 2) * t).clamp(0, box.maxWidth - 2),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
              if (valueLabel != null)
                Center(child: Text(valueLabel!, style: p.textSt)),
            ],
          ),
        );
      },
    );

    if (label != null) {
      return _withTooltip(
        tooltip,
        Row(
          children: [
            Expanded(
              child: Text(
                label!,
                style: p.subSt,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(child: bar),
          ],
        ),
      );
    }

    return _withTooltip(tooltip, bar);
  }
}

/// An inline mini line chart for time-series data.
///
/// Feed it a rolling buffer of values and it renders a compact graph.
/// Auto-scales to the visible data range by default.
///
/// ```dart
/// EguiSparkline(label: 'FPS', values: _fpsHistory, min: 0, max: 120,
///               valueLabel: '${_fps.round()}')
/// ```
class EguiSparkline extends StatelessWidget {
  const EguiSparkline({
    super.key,
    this.label,
    required this.values,
    this.min,
    this.max,
    this.valueLabel,
    this.color,
    this.chartHeight,
    this.tooltip,
  });

  /// Optional left-side label.
  final String? label;

  /// Time-series data points, oldest first.
  final List<double> values;

  /// Fixed lower bound. Defaults to auto (min of [values]).
  final double? min;

  /// Fixed upper bound. Defaults to auto (max of [values]).
  final double? max;

  /// Small text shown in the top-right corner of the chart (e.g. current value).
  final String? valueLabel;

  /// Line and fill color. Defaults to [EguiPalette.sliderFill].
  final Color? color;

  /// Height of the chart area. Defaults to `p.rowHeight * 3`.
  final double? chartHeight;

  /// Optional tooltip shown on hover.
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final lineColor = color ?? p.sliderFill;
    final h = chartHeight ?? p.rowHeight * 3;

    final effectiveMin =
        min ?? (values.isEmpty ? 0.0 : values.reduce(math.min));
    final effectiveMax =
        max ?? (values.isEmpty ? 1.0 : values.reduce(math.max));

    final chart = SizedBox(
      height: h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.widgetBg,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: p.border, width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(1),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _SparklinePainter(
                    values: values,
                    min: effectiveMin,
                    max: effectiveMax,
                    lineColor: lineColor,
                    fillColor: lineColor.withAlpha(0x33),
                  ),
                ),
              ),
              if (valueLabel != null)
                Positioned(
                  top: 2,
                  right: 4,
                  child: Text(
                    valueLabel!,
                    style: p.subSt.copyWith(
                      color: lineColor,
                      shadows: [
                        Shadow(
                          color: p.widgetBg.withAlpha(0xCC),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (label != null) {
      return _withTooltip(
        tooltip,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  label!,
                  style: p.subSt,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Expanded(flex: 2, child: chart),
          ],
        ),
      );
    }

    return _withTooltip(tooltip, chart);
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.values,
    required this.min,
    required this.max,
    required this.lineColor,
    required this.fillColor,
  });

  final List<double> values;
  final double min;
  final double max;
  final Color lineColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final range = max - min;
    if (range == 0) return;

    double xOf(int i) => size.width * i / (values.length - 1);
    double yOf(double v) => size.height * (1 - (v - min) / range);

    final fill = Path()..moveTo(xOf(0), size.height);
    for (int i = 0; i < values.length; i++) {
      fill.lineTo(xOf(i), yOf(values[i]));
    }
    fill
      ..lineTo(xOf(values.length - 1), size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = fillColor);

    final line = Path()..moveTo(xOf(0), yOf(values[0]));
    for (int i = 1; i < values.length; i++) {
      line.lineTo(xOf(i), yOf(values[i]));
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = lineColor
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawCircle(
      Offset(xOf(values.length - 1), yOf(values.last)),
      2,
      Paint()..color = lineColor,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.values != values || old.min != min || old.max != max;
}

/// A single line series for [EguiPlot].
///
/// [points] are (x, y) [Offset] values. [color] is auto-assigned from the
/// palette if omitted.
class EguiSeries {
  const EguiSeries({
    required this.name,
    required this.points,
    this.color,
    this.strokeWidth = 1.5,
  });

  final String name;
  final List<Offset> points;
  final Color? color;
  final double strokeWidth;
}

/// A full XY line chart with grid, labelled axes, tick marks and a legend.
///
/// Pass one or more [EguiSeries]. Bounds auto-scale to the data range;
/// override with [xMin]/[xMax]/[yMin]/[yMax] for fixed axes.
///
/// ```dart
/// EguiPlot(
///   height: 120,
///   series: [
///     EguiSeries(name: 'FPS', points: _fpsPoints),
///     EguiSeries(name: 'ms',  points: _msPoints, color: Color(0xFFa6e3a1)),
///   ],
///   yMin: 0,
/// )
/// ```
class EguiPlot extends StatelessWidget {
  const EguiPlot({
    super.key,
    required this.series,
    this.height = 120,
    this.xLabel,
    this.yLabel,
    this.xMin,
    this.xMax,
    this.yMin,
    this.yMax,
    this.showLegend = true,
    this.tooltip,
  });

  final List<EguiSeries> series;
  final double height;
  final String? xLabel;
  final String? yLabel;
  final double? xMin, xMax, yMin, yMax;
  final bool showLegend;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);

    final defaults = [
      p.sliderFill,
      p.sliderHov,
      p.heading,
      const Color(0xFFa6e3a1),
      const Color(0xFFf38ba8),
      const Color(0xFFfab387),
    ];
    final resolved = series
        .asMap()
        .entries
        .map(
          (e) => _RS(
            name: e.value.name,
            points: e.value.points,
            color: e.value.color ?? defaults[e.key % defaults.length],
            strokeWidth: e.value.strokeWidth,
          ),
        )
        .toList();

    return _withTooltip(
      tooltip,
      DecoratedBox(
        decoration: BoxDecoration(
          color: p.panelBg.withAlpha(0xFF),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: p.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            height: height,
            child: CustomPaint(
              painter: _PlotPainter(
                series: resolved,
                palette: p,
                xMinO: xMin,
                xMaxO: xMax,
                yMinO: yMin,
                yMaxO: yMax,
                showLegend: showLegend,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

class _RS {
  const _RS({
    required this.name,
    required this.points,
    required this.color,
    required this.strokeWidth,
  });
  final String name;
  final List<Offset> points;
  final Color color;
  final double strokeWidth;
}

class _PlotPainter extends CustomPainter {
  _PlotPainter({
    required this.series,
    required this.palette,
    this.xMinO,
    this.xMaxO,
    this.yMinO,
    this.yMaxO,
    required this.showLegend,
  });

  final List<_RS> series;
  final EguiPalette palette;
  final double? xMinO, xMaxO, yMinO, yMaxO;
  final bool showLegend;

  (double, double, double, double) _bounds() {
    var x0 = double.infinity, x1 = double.negativeInfinity;
    var y0 = double.infinity, y1 = double.negativeInfinity;
    for (final s in series) {
      for (final pt in s.points) {
        if (pt.dx < x0) x0 = pt.dx;
        if (pt.dx > x1) x1 = pt.dx;
        if (pt.dy < y0) y0 = pt.dy;
        if (pt.dy > y1) y1 = pt.dy;
      }
    }
    if (x0 == double.infinity) {
      x0 = 0;
      x1 = 1;
    }
    if (y0 == double.infinity) {
      y0 = 0;
      y1 = 1;
    }
    if (x0 == x1) {
      x0 -= 0.5;
      x1 += 0.5;
    }
    if (y0 == y1) {
      y0 -= 0.5;
      y1 += 0.5;
    }
    return (xMinO ?? x0, xMaxO ?? x1, yMinO ?? y0, yMaxO ?? y1);
  }

  static double _nice(double range, bool round) {
    final exp = (math.log(range) / math.ln10).floor();
    final f = range / math.pow(10, exp);
    final nf = round
        ? (f < 1.5
              ? 1.0
              : f < 3
              ? 2.0
              : f < 7
              ? 5.0
              : 10.0)
        : (f <= 1
              ? 1.0
              : f <= 2
              ? 2.0
              : f <= 5
              ? 5.0
              : 10.0);
    return nf * math.pow(10.0, exp.toDouble());
  }

  static List<double> _ticks(double lo, double hi, int n) {
    final step = _nice(_nice(hi - lo, false) / (n - 1), true);
    final start = (lo / step).floor() * step;
    final out = <double>[];
    var v = start;
    while (v <= hi + step * 0.5) {
      if (v >= lo - step * 0.5) out.add(double.parse(v.toStringAsFixed(10)));
      v += step;
    }
    return out;
  }

  static String _fmt(double v) {
    final a = v.abs();
    if (v == 0) return '0';
    if (a >= 10000) return '${(v / 1000).toStringAsFixed(0)}k';
    if (a >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
    if (a >= 100) return v.toStringAsFixed(0);
    if (a >= 10) return v.toStringAsFixed(1);
    return v.toStringAsFixed(2);
  }

  TextPainter _tp(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final (xLo, xHi, yLo, yHi) = _bounds();
    final tickSt = p.subSt.copyWith(fontSize: p.fontSize * 0.85);

    const lPad = 38.0;
    const bPad = 18.0;
    const tPad = 6.0;
    const rPad = 6.0;

    final plot = Rect.fromLTRB(
      lPad,
      tPad,
      size.width - rPad,
      size.height - bPad,
    );

    double px(double x) => plot.left + (x - xLo) / (xHi - xLo) * plot.width;
    double py(double y) => plot.bottom - (y - yLo) / (yHi - yLo) * plot.height;

    final gridP = Paint()
      ..color = p.separator
      ..strokeWidth = 1;
    final axisP = Paint()
      ..color = p.border
      ..strokeWidth = 1;

    for (final y in _ticks(yLo, yHi, 4)) {
      if (y < yLo - 1e-9 || y > yHi + 1e-9) continue;
      final ly = py(y);
      canvas.drawLine(Offset(plot.left, ly), Offset(plot.right, ly), gridP);
      final tp = _tp(_fmt(y), tickSt);
      tp.paint(canvas, Offset(plot.left - tp.width - 3, ly - tp.height / 2));
    }

    for (final x in _ticks(xLo, xHi, 5)) {
      if (x < xLo - 1e-9 || x > xHi + 1e-9) continue;
      final lx = px(x);
      canvas.drawLine(Offset(lx, plot.top), Offset(lx, plot.bottom), gridP);
      final tp = _tp(_fmt(x), tickSt);
      tp.paint(canvas, Offset(lx - tp.width / 2, plot.bottom + 3));
    }

    canvas.drawRect(plot, axisP..style = PaintingStyle.stroke);

    canvas.save();
    canvas.clipRect(plot);
    for (final s in series) {
      if (s.points.length < 2) continue;
      final path = Path();
      var first = true;
      for (final pt in s.points) {
        final x = px(pt.dx), y = py(pt.dy);
        if (first) {
          path.moveTo(x, y);
          first = false;
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = s.color
          ..strokeWidth = s.strokeWidth
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();

    if (showLegend && series.isNotEmpty) {
      const sw = 12.0;
      const gap = 4.0;
      const vg = 3.0;
      const pad = 5.0;

      double maxW = 0;
      final tps = series.map((s) {
        final t = _tp(s.name, tickSt);
        if (t.width > maxW) maxW = t.width;
        return t;
      }).toList();

      final lw = pad * 2 + sw + gap + maxW;
      final lh = pad * 2 + series.length * (tickSt.fontSize! + vg) - vg;
      final lr = Rect.fromLTWH(plot.right - lw - 4, plot.top + 4, lw, lh);

      canvas.drawRRect(
        RRect.fromRectAndRadius(lr, const Radius.circular(2)),
        Paint()..color = p.panelBg.withAlpha(0xEE),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(lr, const Radius.circular(2)),
        Paint()
          ..color = p.border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );

      var ey = lr.top + pad;
      for (var i = 0; i < series.length; i++) {
        final rowH = tps[i].height;
        final midY = ey + rowH / 2;
        canvas.drawLine(
          Offset(lr.left + pad, midY),
          Offset(lr.left + pad + sw, midY),
          Paint()
            ..color = series[i].color
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round,
        );
        tps[i].paint(canvas, Offset(lr.left + pad + sw + gap, ey));
        ey += rowH + vg;
      }
    }
  }

  @override
  bool shouldRepaint(_PlotPainter old) => true;
}

/// A compact egui-style checkbox with an inline label.
///
/// ```dart
/// EguiCheckbox(
///   label: 'Cast Shadows',
///   value: _castShadows,
///   onChanged: (v) => setState(() => _castShadows = v),
/// )
/// ```
class EguiCheckbox extends StatefulWidget {
  const EguiCheckbox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.tooltip,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? tooltip;

  @override
  State<EguiCheckbox> createState() => _EguiCheckboxState();
}

class _EguiCheckboxState extends State<EguiCheckbox> {
  bool _hov = false;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    return _withTooltip(
      widget.tooltip,
      MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hov = true),
        onExit: (_) => setState(() => _hov = false),
        child: GestureDetector(
          onTap: () => widget.onChanged(!widget.value),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 40),
                width: p.checkSize,
                height: p.checkSize,
                decoration: BoxDecoration(
                  color: widget.value
                      ? (_hov ? p.sliderHov : p.sliderFill)
                      : (_hov ? p.widgetHov : p.widgetBg),
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(
                    color: _hov ? p.borderHov : p.border,
                    width: 1,
                  ),
                ),
                child: widget.value
                    ? Center(
                        child: Text(
                          '✓',
                          style: TextStyle(
                            fontFamily: p.fontFamily,
                            fontSize: 9,
                            color: p.onAccent,
                            height: 1,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 5),
              Text(widget.label, style: p.textSt),
            ],
          ),
        ),
      ),
    );
  }
}

/// A plain text label styled with the egui font.
///
/// Use [muted] for secondary / hint text, leave it off for normal body text.
/// For a labeled value row pair, use the [row] constructor:
///
/// ```dart
/// EguiLabel.row(label: 'Version', value: '0.1.0')
/// ```
class EguiLabel extends StatelessWidget {
  const EguiLabel(this.text, {super.key, this.muted = false}) : _value = null;

  /// Side-by-side label / value pair, same layout as sliders and combos.
  const EguiLabel.row({super.key, required String label, required String value})
    : text = label,
      _value = value,
      muted = false;

  final String text;
  final String? _value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    if (_value != null) {
      return Row(
        children: [
          Expanded(
            child: Text(text, style: p.subSt, overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            child: Text(
              _value,
              style: p.textSt,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      );
    }
    return Text(text, style: muted ? p.subSt : p.textSt);
  }
}

/// A thin horizontal separator line, styled with the palette separator colour.
///
/// Drop it anywhere inside a [Column] to visually divide content groups
/// without the overhead of a full [EguiSection] header.
///
/// ```dart
/// const EguiSeparator()                  // plain line
/// const EguiSeparator(label: 'Physics')  // line with centered label
/// ```
class EguiSeparator extends StatelessWidget {
  const EguiSeparator({super.key, this.label});

  /// Optional centred label. When set the line is split either side of it.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    if (label == null) {
      return Divider(height: 9, thickness: 1, color: p.separator);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Divider(height: 1, thickness: 1, color: p.separator)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Text(label!, style: p.subSt),
          ),
          Expanded(child: Divider(height: 1, thickness: 1, color: p.separator)),
        ],
      ),
    );
  }
}

/// A single-line text input styled to match egui's compact dark-mode look.
///
/// When [label] is provided it renders as a left-label / right-field row,
/// matching the layout of [EguiSlider] and [EguiCombo].
///
/// ```dart
/// EguiTextField(
///   label: 'Name',
///   hint: 'entity name…',
///   value: _name,
///   onChanged: (v) => setState(() => _name = v),
/// )
/// ```
class EguiTextField extends StatefulWidget {
  const EguiTextField({
    super.key,
    this.label,
    this.hint,
    this.value = '',
    this.onChanged,
    this.onSubmitted,
    this.tooltip,
  });

  final String? label;
  final String? hint;
  final String value;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? tooltip;

  @override
  State<EguiTextField> createState() => _EguiTextFieldState();
}

class _EguiTextFieldState extends State<EguiTextField> {
  late final TextEditingController _ctrl;
  final _focusNode = FocusNode();
  bool _focused = false;
  bool _hov = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value);
    _focusNode.addListener(() {
      setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void didUpdateWidget(EguiTextField old) {
    super.didUpdateWidget(old);
    // Only sync the controller from outside when the user is not typing.
    // While focused, the user owns the controller — external rebuilds must not interrupt.
    if (!_focusNode.hasFocus && widget.value != _ctrl.text) {
      _ctrl.text = widget.value;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final active = _focused || _hov;

    final field = MouseRegion(
      cursor: SystemMouseCursors.text,
      onEnter: (_) => setState(() => _hov = true),
      onExit: (_) => setState(() => _hov = false),
      child: GestureDetector(
        onTap: () => _focusNode.requestFocus(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 40),
          height: p.rowHeight,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: active ? p.widgetHov : p.widgetBg,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(
              color: _focused
                  ? p.sliderFill
                  : active
                  ? p.borderHov
                  : p.border,
            ),
          ),
          alignment: Alignment.centerLeft,
          // EditableText is the raw primitive — no Material, no theme, no decoration.
          child: EditableText(
            controller: _ctrl,
            focusNode: _focusNode,
            style: p.textSt,
            cursorColor: p.sliderFill,
            backgroundCursorColor: Colors.transparent,
            cursorWidth: 1,
            cursorHeight: p.fontSize,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
          ),
        ),
      ),
    );

    if (widget.label != null) {
      return _withTooltip(
        widget.tooltip,
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label!,
                style: p.subSt,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(child: field),
          ],
        ),
      );
    }

    return _withTooltip(widget.tooltip, field);
  }
}

class _ArrowBtn extends StatefulWidget {
  const _ArrowBtn({required this.direction, required this.onPressed});
  final _TriDir direction;
  final VoidCallback onPressed;

  @override
  State<_ArrowBtn> createState() => _ArrowBtnState();
}

class _ArrowBtnState extends State<_ArrowBtn> {
  final ValueNotifier<bool> _hov = ValueNotifier(false);
  final ValueNotifier<bool> _prs = ValueNotifier(false);

  @override
  void dispose() {
    _hov.dispose();
    _prs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _hov.value = true,
      onExit: (_) {
        _hov.value = false;
        _prs.value = false;
      },
      child: GestureDetector(
        onTapDown: (_) => _prs.value = true,
        onTapUp: (_) {
          _prs.value = false;
          widget.onPressed();
        },
        onTapCancel: () => _prs.value = false,
        child: ListenableBuilder(
          listenable: Listenable.merge([_hov, _prs]),
          builder: (context, _) {
            final hov = _hov.value;
            final prs = _prs.value;
            return DecoratedBox(
              decoration: BoxDecoration(
                color: prs
                    ? p.widgetPrs
                    : hov
                    ? p.widgetHov
                    : p.widgetBg,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(
                  color: hov ? p.borderHov : p.border,
                  width: 1,
                ),
              ),
              child: SizedBox(
                width: p.rowHeight,
                height: p.rowHeight,
                child: Center(
                  child: _TriArrow(
                    direction: widget.direction,
                    color: p.subText,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A sliding on/off toggle switch.
///
/// More prominent than [EguiCheckbox] — use for top-level feature flags.
/// Label sits on the left, switch on the right.
///
/// ```dart
/// EguiToggle(
///   label: 'Post Processing',
///   value: _postFx,
///   onChanged: (v) => setState(() => _postFx = v),
/// )
/// ```
class EguiToggle extends StatefulWidget {
  const EguiToggle({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.tooltip,
  });

  final String? label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? tooltip;

  @override
  State<EguiToggle> createState() => _EguiToggleState();
}

class _EguiToggleState extends State<EguiToggle> {
  bool _hov = false;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final trackH = p.checkSize;
    final trackW = trackH * 2.0;
    final thumbSize = trackH - 4;

    final track = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hov = true),
      onExit: (_) => setState(() => _hov = false),
      child: GestureDetector(
        onTap: () => widget.onChanged(!widget.value),
        child: SizedBox(
          width: trackW,
          height: trackH,
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(trackH),
                    color: widget.value
                        ? (_hov ? p.sliderHov : p.sliderFill)
                        : (_hov ? p.widgetHov : p.widgetBg),
                    border: Border.all(
                      color: widget.value ? Colors.transparent : p.border,
                      width: 1,
                    ),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                left: widget.value ? trackW - thumbSize - 2 : 2,
                top: 2,
                width: thumbSize,
                height: thumbSize,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xEEFFFFFF),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x44000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.label != null) {
      return _withTooltip(
        widget.tooltip,
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label!,
                style: p.textSt,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            track,
          ],
        ),
      );
    }

    return _withTooltip(widget.tooltip, track);
  }
}

/// A single radio button. Pair with others that share the same [groupValue]
/// and [onChanged] to form a mutually-exclusive selection.
///
/// For a self-contained list use [EguiRadioGroup].
///
/// ```dart
/// for (final mode in ['Off', 'Static', 'Dynamic'])
///   EguiRadio<String>(
///     label: mode,
///     value: mode,
///     groupValue: _shadowMode,
///     onChanged: (v) => setState(() => _shadowMode = v),
///   )
/// ```
class EguiRadio<T> extends StatefulWidget {
  const EguiRadio({
    super.key,
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  final String label;

  /// The value this radio button represents.
  final T value;

  /// The currently selected value in the group.
  final T groupValue;

  final ValueChanged<T> onChanged;

  @override
  State<EguiRadio<T>> createState() => _EguiRadioState<T>();
}

class _EguiRadioState<T> extends State<EguiRadio<T>> {
  bool _hov = false;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final selected = widget.value == widget.groupValue;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hov = true),
      onExit: (_) => setState(() => _hov = false),
      child: GestureDetector(
        onTap: () => widget.onChanged(widget.value),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 40),
              width: p.checkSize,
              height: p.checkSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _hov ? p.widgetHov : p.widgetBg,
                border: Border.all(
                  color: selected
                      ? p.sliderFill
                      : (_hov ? p.borderHov : p.border),
                  width: 1,
                ),
              ),
              child: selected
                  ? Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 40),
                        width: p.checkSize * 0.45,
                        height: p.checkSize * 0.45,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _hov ? p.sliderHov : p.sliderFill,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 5),
            Text(widget.label, style: p.textSt),
          ],
        ),
      ),
    );
  }
}

/// A vertical list of mutually-exclusive [EguiRadio] buttons.
///
/// ```dart
/// EguiRadioGroup<String>(
///   value: _mode,
///   items: const ['PBR', 'Unlit', 'Toon'],
///   itemLabel: (s) => s,
///   onChanged: (v) => setState(() => _mode = v),
/// )
/// ```
class EguiRadioGroup<T> extends StatelessWidget {
  const EguiRadioGroup({
    super.key,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
  });

  final T value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 2),
          EguiRadio<T>(
            label: itemLabel(items[i]),
            value: items[i],
            groupValue: value,
            onChanged: onChanged,
          ),
        ],
      ],
    );
  }
}

/// A labeled dropdown combo box with optional prev/next arrow buttons.
///
/// ```dart
/// EguiCombo<String>(
///   label: 'Render Mode',
///   value: _mode,
///   items: const ['Forward', 'Deferred', 'Wireframe'],
///   itemLabel: (s) => s,
///   onChanged: (v) => setState(() => _mode = v),
/// )
/// ```
class EguiCombo<T> extends StatefulWidget {
  const EguiCombo({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.onPrev,
    this.onNext,
    this.tooltip,
  });

  final String label;
  final T value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T> onChanged;

  /// Optional callback for the ‹ prev button (shown only if non-null).
  final VoidCallback? onPrev;

  /// Optional callback for the › next button (shown only if non-null).
  final VoidCallback? onNext;
  final String? tooltip;

  @override
  State<EguiCombo<T>> createState() => _EguiComboState<T>();
}

class _EguiComboState<T> extends State<EguiCombo<T>> {
  final ValueNotifier<bool> _hov = ValueNotifier(false);
  final ValueNotifier<bool> _open = ValueNotifier(false);
  final _controlKey = GlobalKey();
  OverlayEntry? _dropEntry;

  @override
  void dispose() {
    _dropEntry?.remove();
    _hov.dispose();
    _open.dispose();
    super.dispose();
  }

  void _openDropdown(EguiPalette p) {
    if (_open.value) return;
    final box = _controlKey.currentContext!.findRenderObject()! as RenderBox;
    final off = box.localToGlobal(Offset.zero);
    final w = box.size.width;

    _dropEntry = OverlayEntry(
      builder: (ctx) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeDropdown,
              ),
            ),
            Positioned(
              left: off.dx,
              top: off.dy + box.size.height + 1,
              width: w,
              child: Material(
                color: Colors.transparent,
                textStyle: p.textSt,
                child: EguiScope(
                  palette: p,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.panelBg.withAlpha(0xFF),
                      borderRadius: BorderRadius.circular(2),
                      border: Border.all(color: p.borderHov),
                      boxShadow: p.shadows
                          ? const [
                              BoxShadow(
                                color: Color(0xAA000000),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: widget.items.map((item) {
                          return _EguiDropItem(
                            label: widget.itemLabel(item),
                            selected: item == widget.value,
                            palette: p,
                            onTap: () {
                              _closeDropdown();
                              widget.onChanged(item);
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_dropEntry!);
    _open.value = true;
  }

  void _closeDropdown() {
    _dropEntry?.remove();
    _dropEntry = null;
    if (mounted) _open.value = false;
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final dropdown = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _hov.value = true,
      onExit: (_) => _hov.value = false,
      child: GestureDetector(
        onTap: () => _openDropdown(p),
        child: ListenableBuilder(
          listenable: Listenable.merge([_hov, _open]),
          builder: (context, _) {
            final active = _hov.value || _open.value;
            return DecoratedBox(
              decoration: BoxDecoration(
                color: active ? p.widgetHov : p.widgetBg,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(
                  color: active ? p.borderHov : p.border,
                  width: 1,
                ),
              ),
              child: SizedBox(
                key: _controlKey,
                height: p.rowHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.itemLabel(widget.value),
                          style: p.textSt,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _TriArrow(direction: _TriDir.down, color: p.subText),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    return _withTooltip(
      widget.tooltip,
      Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: p.subSt,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  if (widget.onPrev != null) ...[
                    _ArrowBtn(
                      direction: _TriDir.left,
                      onPressed: widget.onPrev!,
                    ),
                    const SizedBox(width: 2),
                  ],
                  Expanded(child: dropdown),
                  if (widget.onNext != null) ...[
                    const SizedBox(width: 2),
                    _ArrowBtn(
                      direction: _TriDir.right,
                      onPressed: widget.onNext!,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EguiDropItem extends StatefulWidget {
  const _EguiDropItem({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final EguiPalette palette;
  final VoidCallback onTap;

  @override
  State<_EguiDropItem> createState() => _EguiDropItemState();
}

class _EguiDropItemState extends State<_EguiDropItem> {
  final ValueNotifier<bool> _hov = ValueNotifier(false);

  @override
  void dispose() {
    _hov.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _hov.value = true,
      onExit: (_) => _hov.value = false,
      child: GestureDetector(
        onTap: widget.onTap,
        child: ListenableBuilder(
          listenable: _hov,
          builder: (context, _) => DecoratedBox(
            decoration: BoxDecoration(
              color: _hov.value ? p.widgetHov : Colors.transparent,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              child: Text(
                widget.label,
                style: p.textSt.copyWith(
                  color: widget.selected ? p.heading : p.text,
                  fontWeight: widget.selected
                      ? FontWeight.bold
                      : FontWeight.normal,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A collapsible section with a heading, chevron, and separator line.
///
/// ```dart
/// EguiSection(
///   title: 'Transform',
///   children: [
///     EguiSlider(label: 'X', value: x, min: -10, max: 10,
///                valueLabel: x.toStringAsFixed(2), onChanged: ...),
///   ],
/// )
/// ```
class EguiSection extends StatefulWidget {
  const EguiSection({
    super.key,
    required this.title,
    required this.children,
    this.initiallyExpanded = true,
  });

  final String title;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  State<EguiSection> createState() => _EguiSectionState();
}

class _EguiSectionState extends State<EguiSection> {
  late final ValueNotifier<bool> _exp;

  @override
  void initState() {
    super.initState();
    _exp = ValueNotifier<bool>(widget.initiallyExpanded);
  }

  @override
  void dispose() {
    _exp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    return ValueListenableBuilder<bool>(
      valueListenable: _exp,
      builder: (context, expanded, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => _exp.value = !expanded,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      child: Center(
                        child: _TriArrow(
                          direction: expanded ? _TriDir.down : _TriDir.right,
                          color: p.heading,
                        ),
                      ),
                    ),
                    Text(
                      widget.title,
                      style: p.textSt.copyWith(color: p.heading),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Divider(
                        color: p.separator,
                        height: 1,
                        thickness: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < widget.children.length; i++) ...[
                    if (i > 0) const SizedBox(height: 3),
                    widget.children[i],
                  ],
                ],
              ),
            )
          else
            const SizedBox(height: 2),
        ],
      ),
    );
  }
}

/// A collapsible tree for scene hierarchies, file browsers, or any nested data.
///
/// Compose [EguiTreeNode]s freely — nodes with [children] get an expand arrow,
/// leaf nodes get a plain indent spacer.
///
/// ```dart
/// EguiTree(children: [
///   EguiTreeNode(
///     label: 'Scene',
///     children: [
///       EguiTreeNode(label: 'Camera'),
///       EguiTreeNode(label: 'Player', selected: true, onTap: () {}),
///     ],
///   ),
/// ])
/// ```
class EguiTree extends StatelessWidget {
  const EguiTree({super.key, required this.children});

  final List<EguiTreeNode> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: children,
  );
}

/// A single node inside an [EguiTree].
///
/// Manages its own expanded/collapsed state. [selected] highlights the row
/// with the palette accent color. Tap anywhere on the row to toggle children
/// and fire [onTap].
///
/// ```dart
/// EguiTreeNode(
///   label: 'Characters',
///   selected: _selected == 'Characters',
///   onTap: () => setState(() => _selected = 'Characters'),
///   children: [
///     EguiTreeNode(label: 'Player', ...),
///     EguiTreeNode(label: 'Enemy_01', ...),
///   ],
/// )
/// ```
class EguiTreeNode extends StatefulWidget {
  const EguiTreeNode({
    super.key,
    required this.label,
    this.children = const [],
    this.selected = false,
    this.onTap,
    this.initiallyExpanded = true,
    this.tooltip,
  });

  final String label;
  final List<EguiTreeNode> children;

  /// Highlights the row with the accent fill.
  final bool selected;

  final VoidCallback? onTap;
  final bool initiallyExpanded;
  final String? tooltip;

  @override
  State<EguiTreeNode> createState() => _EguiTreeNodeState();
}

class _EguiTreeNodeState extends State<EguiTreeNode> {
  late bool _expanded;
  bool _hov = false;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final hasChildren = widget.children.isNotEmpty;

    final Color bg = _hov
        ? p.widgetHov
        : (widget.selected ? p.widgetBg : Colors.transparent);

    final row = _withTooltip(
      widget.tooltip,
      MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hov = true),
        onExit: (_) => setState(() => _hov = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (hasChildren) setState(() => _expanded = !_expanded);
            widget.onTap?.call();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 40),
            color: bg,
            height: p.rowHeight,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 10,
                  child: hasChildren
                      ? Center(
                          child: _TriArrow(
                            direction: _expanded ? _TriDir.down : _TriDir.right,
                            color: p.subText,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    widget.label,
                    style: p.textSt.copyWith(
                      color: widget.selected ? p.sliderFill : p.text,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        row,
        AnimatedSize(
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOut,
          child: hasChildren && _expanded
              ? Container(
                  // line sits at x=9 (arrow center), 3px gap before content
                  margin: const EdgeInsets.only(left: 9),
                  padding: const EdgeInsets.only(left: 3),
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: p.border, width: 1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: widget.children,
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// A compact data table with a header row and optional row selection.
///
/// Columns are sized by flex weights — equal by default, override with
/// [columnWidths]. Pass [selectedRow] + [onRowTap] for interactive selection.
///
/// ```dart
/// EguiTable(
///   columns: const ['Entity', 'Type', 'Status'],
///   rows: const [
///     ['Player',    'Mesh',   'Active'],
///     ['Camera',    'Camera', 'Main'],
///     ['Sun Light', 'Light',  'Baked'],
///   ],
///   selectedRow: _selectedRow,
///   onRowTap: (i) => setState(() => _selectedRow = i),
/// )
/// ```
class EguiTable extends StatefulWidget {
  const EguiTable({
    super.key,
    required this.columns,
    required this.rows,
    this.columnWidths,
    this.selectedRow,
    this.onRowTap,
    this.tooltip,
  });

  /// Column header labels.
  final List<String> columns;

  /// Table data — each inner list must have the same length as [columns].
  final List<List<String>> rows;

  /// Flex weight for each column. Defaults to equal widths.
  final List<int>? columnWidths;

  /// Index of the currently selected row, or null for no selection.
  final int? selectedRow;

  /// Called when the user taps a row.
  final ValueChanged<int>? onRowTap;

  final String? tooltip;

  @override
  State<EguiTable> createState() => _EguiTableState();
}

class _EguiTableState extends State<EguiTable> {
  int? _hovRow;

  List<int> get _flex =>
      widget.columnWidths ?? List.filled(widget.columns.length, 1);

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);

    Widget cell(String text, TextStyle style, int col) => Expanded(
      flex: _flex[col],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(text, style: style, overflow: TextOverflow.ellipsis),
      ),
    );

    final header = DecoratedBox(
      decoration: BoxDecoration(
        color: p.widgetBg,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: Row(
        children: [
          for (var col = 0; col < widget.columns.length; col++)
            cell(widget.columns[col], p.subSt, col),
        ],
      ),
    );

    final dataRows = <Widget>[];
    for (var row = 0; row < widget.rows.length; row++) {
      final selected = widget.selectedRow == row;
      final hovered = _hovRow == row;

      dataRows.add(
        MouseRegion(
          cursor: widget.onRowTap != null
              ? SystemMouseCursors.click
              : MouseCursor.defer,
          onEnter: (_) => setState(() => _hovRow = row),
          onExit: (_) => setState(() {
            if (_hovRow == row) _hovRow = null;
          }),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onRowTap != null ? () => widget.onRowTap!(row) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 40),
              color: selected
                  ? p.widgetBg
                  : hovered
                  ? p.widgetHov
                  : Colors.transparent,
              child: Row(
                children: [
                  for (var col = 0; col < widget.rows[row].length; col++)
                    cell(
                      widget.rows[row][col],
                      p.textSt.copyWith(
                        color: selected ? p.sliderFill : p.text,
                      ),
                      col,
                    ),
                ],
              ),
            ),
          ),
        ),
      );

      if (row < widget.rows.length - 1) {
        dataRows.add(Divider(height: 1, thickness: 1, color: p.separator));
      }
    }

    return _withTooltip(
      widget.tooltip,
      DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: p.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [header, ...dataRows],
          ),
        ),
      ),
    );
  }
}

/// A scroll area that wraps any content with an egui-style thin scrollbar.
///
/// Constrain the height with [maxHeight] to make the content scrollable.
/// The scrollbar is 4 px wide, rounded, and only appears while scrolling —
/// matching egui's auto-hide behaviour. No glow/overscroll effects.
///
/// ```dart
/// EguiScrollArea(
///   maxHeight: 160,
///   child: EguiTable(columns: ..., rows: ...),
/// )
/// ```
class EguiScrollArea extends StatefulWidget {
  const EguiScrollArea({
    super.key,
    required this.child,
    this.maxHeight,
    this.scrollDirection = Axis.vertical,
  });

  final Widget child;
  final double? maxHeight;
  final Axis scrollDirection;

  @override
  State<EguiScrollArea> createState() => _EguiScrollAreaState();
}

class _EguiScrollAreaState extends State<EguiScrollArea> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);

    Widget content = ScrollConfiguration(
      behavior: const _NoGlowBehavior(),
      child: RawScrollbar(
        controller: _controller,
        thumbColor: p.subText.withAlpha(0xAA),
        thickness: 4,
        radius: const Radius.circular(2),
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: widget.scrollDirection,
          child: widget.child,
        ),
      ),
    );

    if (widget.maxHeight != null) {
      content = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight!),
        child: content,
      );
    }

    return content;
  }
}

class _NoGlowBehavior extends ScrollBehavior {
  const _NoGlowBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}

/// A collapsible titled panel designed for use inside [EguiColumn].
///
/// Has its own title bar with collapse arrow, but no drag logic — dragging
/// is owned by the parent [EguiColumn]. Collapse/expand animates smoothly
/// so siblings below slide up naturally.
///
/// ```dart
/// EguiPane(
///   title: 'Transform',
///   child: _transformContent(),
/// )
/// ```
class EguiPane extends StatefulWidget {
  const EguiPane({
    super.key,
    required this.title,
    required this.child,
    this.initiallyExpanded = true,
    this.contentPadding = const EdgeInsets.all(8),
  });

  final String title;
  final Widget child;
  final bool initiallyExpanded;
  final EdgeInsets contentPadding;

  @override
  State<EguiPane> createState() => _EguiPaneState();
}

class _EguiPaneState extends State<EguiPane> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: p.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: p.widgetBg),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 12,
                          child: Center(
                            child: _TriArrow(
                              direction: _expanded
                                  ? _TriDir.down
                                  : _TriDir.right,
                              color: p.heading,
                            ),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          widget.title,
                          style: p.textSt.copyWith(color: p.heading),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 100),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? ColoredBox(
                      color: p.panelBg.withAlpha(0xFF),
                      child: Padding(
                        padding: widget.contentPadding,
                        child: widget.child,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

/// A compact tab strip that switches between content panels.
///
/// The strip sits at the top of a bordered container — the active tab is
/// underlined with [EguiPalette.sliderFill], inactive tabs are muted.
/// Content fades when switching.
///
/// ```dart
/// EguiTabBar(
///   tabs: const ['Material', 'Physics', 'Debug'],
///   children: [
///     _materialContent(),
///     _physicsContent(),
///     _debugContent(),
///   ],
/// )
/// ```
class EguiTabBar extends StatefulWidget {
  const EguiTabBar({
    super.key,
    required this.tabs,
    required this.children,
    this.initialIndex = 0,
    this.onChanged,
    this.contentPadding = const EdgeInsets.all(8),
  }) : assert(tabs.length > 0),
       assert(tabs.length == children.length),
       assert(initialIndex >= 0 && initialIndex < tabs.length);

  final List<String> tabs;
  final List<Widget> children;
  final int initialIndex;
  final ValueChanged<int>? onChanged;
  final EdgeInsets contentPadding;

  @override
  State<EguiTabBar> createState() => _EguiTabBarState();
}

class _EguiTabBarState extends State<EguiTabBar> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = _clampIndex(widget.initialIndex);
  }

  @override
  void didUpdateWidget(EguiTabBar old) {
    super.didUpdateWidget(old);
    _index = _clampIndex(_index);
  }

  int _clampIndex(int index) {
    if (widget.children.isEmpty) return 0;
    return index.clamp(0, widget.children.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    if (widget.tabs.isEmpty || widget.children.isEmpty) {
      return const SizedBox.shrink();
    }
    final activeIndex = _clampIndex(_index);

    final strip = DecoratedBox(
      decoration: BoxDecoration(
        color: p.widgetBg,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < widget.tabs.length; i++)
            _EguiTab(
              label: widget.tabs[i],
              active: i == activeIndex,
              onTap: () {
                setState(() => _index = i);
                widget.onChanged?.call(i);
              },
            ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: p.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            strip,
            ColoredBox(
              color: p.panelBg.withAlpha(0xFF),
              child: Padding(
                padding: widget.contentPadding,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 80),
                  transitionBuilder: (child, anim) =>
                      FadeTransition(opacity: anim, child: child),
                  child: KeyedSubtree(
                    key: ValueKey(activeIndex),
                    child: widget.children[activeIndex],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EguiTab extends StatefulWidget {
  const _EguiTab({
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_EguiTab> createState() => _EguiTabState();
}

class _EguiTabState extends State<_EguiTab> {
  bool _hov = false;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hov = true),
      onExit: (_) => setState(() => _hov = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _hov && !widget.active ? p.widgetHov : Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: widget.active ? p.sliderFill : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            widget.label,
            style: p.textSt.copyWith(color: widget.active ? p.text : p.subText),
          ),
        ),
      ),
    );
  }
}

/// A vertically-stacked group of [EguiPane] widgets, optionally draggable
/// as a single unit.
///
/// When a pane collapses the panes below slide up automatically — no
/// coordination required. A thin drag-grip strip sits at the top. The column
/// scrolls when total content exceeds the screen height.
///
/// ```dart
/// EguiColumn(
///   maxWidth: 250,
///   children: [
///     EguiPane(title: 'Transform', child: transformContent),
///     EguiPane(title: 'Material',  child: materialContent),
///     EguiPane(title: 'Physics',   child: physicsContent),
///   ],
/// )
/// ```
class EguiColumn extends StatefulWidget {
  const EguiColumn({
    super.key,
    required this.children,
    this.maxWidth = 260,
    this.draggable = true,
    this.gap = 3,
  });

  final List<Widget> children;
  final double maxWidth;
  final bool draggable;

  /// Vertical gap between panes.
  final double gap;

  @override
  State<EguiColumn> createState() => _EguiColumnState();
}

class _EguiColumnState extends State<EguiColumn> {
  OverlayEntry? _entry;
  Offset _pos = Offset.zero;
  bool _dragging = false;
  EguiPalette _palette = EguiPalette.macchiato;

  @override
  void initState() {
    super.initState();
    if (widget.draggable) {
      _scheduleOverlayInsert();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = EguiScope.of(context);
    if (p != _palette) {
      _palette = p;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _entry?.markNeedsBuild();
      });
    }
  }

  @override
  void didUpdateWidget(EguiColumn old) {
    super.didUpdateWidget(old);
    if (widget.draggable != old.draggable) {
      if (widget.draggable) {
        _scheduleOverlayInsert();
      } else {
        _removeOverlay();
      }
    } else if (_entry != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _entry?.markNeedsBuild();
      });
    }
  }

  @override
  void dispose() {
    _entry?.remove();
    _entry = null;
    super.dispose();
  }

  void _scheduleOverlayInsert() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.draggable && _entry == null) {
        _insertOverlay();
      }
    });
  }

  void _insertOverlay() {
    if (!mounted || _entry != null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    _pos = box.localToGlobal(Offset.zero);
    _palette = EguiScope.of(context);
    _entry = OverlayEntry(builder: _buildEntry);
    Overlay.of(context).insert(_entry!);
    setState(() {});
  }

  void _removeOverlay() {
    final hadEntry = _entry != null;
    _entry?.remove();
    _entry = null;
    _dragging = false;
    if (mounted && hadEntry) setState(() {});
  }

  Widget _buildEntry(BuildContext ctx) {
    final screenH = MediaQuery.of(ctx).size.height;
    return Positioned(
      left: _pos.dx,
      top: _pos.dy,
      child: Material(
        color: Colors.transparent,
        textStyle: _palette.textSt,
        child: EguiScope(
          palette: _palette,
          child: _buildBody(_palette, screenH - 32),
        ),
      ),
    );
  }

  Widget _buildBody(EguiPalette p, double maxH) {
    final grip = MouseRegion(
      cursor: _dragging ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) {
          _dragging = true;
          _entry?.markNeedsBuild();
        },
        onPanUpdate: (d) {
          _pos += d.delta;
          _entry?.markNeedsBuild();
        },
        onPanEnd: (_) {
          _dragging = false;
          _entry?.markNeedsBuild();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _dragging ? p.widgetHov : p.widgetBg,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: _dragging ? p.borderHov : p.border),
          ),
          child: const SizedBox(height: 10),
        ),
      ),
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.draggable) ...[grip, SizedBox(height: widget.gap)],
        for (int i = 0; i < widget.children.length; i++) ...[
          if (i > 0) SizedBox(height: widget.gap),
          widget.children[i],
        ],
      ],
    );

    if (maxH.isFinite) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth, maxHeight: maxH),
        child: SingleChildScrollView(child: content),
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_entry != null) return const SizedBox.shrink();
    return _buildBody(EguiScope.of(context), double.infinity);
  }
}

/// A bare floating panel — just background, border and drop shadow.
///
/// For a panel with a title bar, use [EguiWindow].
///
/// ```dart
/// EguiPanel(
///   maxWidth: 200,
///   child: Padding(
///     padding: EdgeInsets.all(8),
///     child: Column(
///       mainAxisSize: MainAxisSize.min,
///       children: [
///         EguiStatusText('60 fps'),
///         EguiStatusText('vram: 1.2 GB'),
///       ],
///     ),
///   ),
/// )
/// ```
class EguiPanel extends StatelessWidget {
  const EguiPanel({
    super.key,
    required this.child,
    this.maxWidth = 300,
    this.maxHeight = double.infinity,
  });

  final Widget child;
  final double maxWidth;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.panelBg,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: p.border),
          boxShadow: p.shadows
              ? const [
                  BoxShadow(
                    color: Color(0x99000000),
                    blurRadius: 18,
                    offset: Offset(0, 10),
                  ),
                ]
              : null,
        ),
        child: child,
      ),
    );
  }
}

/// A floating window panel with a title bar, matching the egui `Window` style.
///
/// - Set [collapsible] to allow folding the body by clicking the title bar.
/// - Set [draggable] to let the user drag the window by its title bar.
///   Works best when placed inside a [Stack] — the window translates itself
///   relative to wherever it was initially laid out.
/// - Set [resizable] to give the content a bounded, user-resizable area.
/// - Content is scrollable when [maxHeight] is finite.
/// - For a bare panel without a title bar use [EguiPanel].
///
/// ```dart
/// // Collapsible + draggable
/// Positioned(
///   top: 12, left: 12,
///   child: EguiWindow(
///     title: 'Inspector',
///     collapsible: true,
///     draggable: true,
///     maxWidth: 240,
///     child: Padding(
///       padding: EdgeInsets.all(8),
///       child: Column(children: [ /* widgets */ ]),
///     ),
///   ),
/// )
/// ```
const double _kWindowDefaultResizableHeight = 240;
const double _kWindowResizeHandleSize = 14;
const ValueKey<String> _kWindowResizeHandleKey = ValueKey<String>(
  'egui-window-resize-handle',
);

class EguiWindow extends StatefulWidget {
  const EguiWindow({
    super.key,
    required this.title,
    required this.child,
    this.maxWidth = 300,
    this.maxHeight = double.infinity,
    this.initialWidth,
    this.initialHeight,
    this.minWidth = 120,
    this.minHeight = 80,
    this.contentPadding = const EdgeInsets.all(8),
    this.collapsible = false,
    this.initiallyCollapsed = false,
    this.draggable = false,
    this.resizable = false,
  });

  final String title;
  final Widget child;

  /// Maximum frame width. In resizable mode this is also the resize upper bound.
  final double maxWidth;

  /// Maximum frame height. In resizable mode this is also the resize upper bound.
  final double maxHeight;

  /// Starting frame width when [resizable] is true.
  ///
  /// Defaults to [maxWidth] when finite, otherwise `300`.
  final double? initialWidth;

  /// Starting frame height when [resizable] is true.
  ///
  /// Defaults to [maxHeight] when finite, otherwise `240`.
  final double? initialHeight;

  /// Minimum frame width when [resizable] is true.
  final double minWidth;

  /// Minimum frame height when [resizable] is true.
  final double minHeight;

  final EdgeInsets contentPadding;

  /// Allow folding/unfolding the body by clicking the title bar.
  final bool collapsible;

  /// Start in the collapsed (title-bar-only) state.
  final bool initiallyCollapsed;

  /// Allow dragging the window by its title bar.
  /// When enabled the window is hoisted into the [Overlay] so it can move
  /// freely across the entire screen without being clipped by any parent.
  final bool draggable;

  /// Allow resizing the window from its bottom-right corner.
  ///
  /// This is useful for bounded custom views like canvases, node editors,
  /// timelines, and embedded inspectors.
  final bool resizable;

  @override
  State<EguiWindow> createState() => _EguiWindowState();
}

class _EguiWindowState extends State<EguiWindow> {
  late bool _collapsed;
  bool _dragging = false;
  bool _resizing = false;
  late double _windowWidth;
  late double _windowHeight;
  final ScrollController _scrollController = ScrollController();

  OverlayEntry? _entry;
  Offset _pos = Offset.zero;
  EguiPalette _palette = EguiPalette.macchiato;

  @override
  void initState() {
    super.initState();
    _collapsed = widget.initiallyCollapsed;
    _windowWidth = _initialWindowWidth();
    _windowHeight = _initialWindowHeight();
    if (widget.draggable) {
      _scheduleOverlayInsert();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = EguiScope.of(context);
    if (p != _palette) {
      _palette = p;
      // Cannot call markNeedsBuild during a build — defer to next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _entry?.markNeedsBuild();
      });
    }
  }

  @override
  void didUpdateWidget(EguiWindow old) {
    super.didUpdateWidget(old);
    if (widget.resizable && !old.resizable) {
      _windowWidth = _initialWindowWidth();
      _windowHeight = _initialWindowHeight();
    }
    if (widget.resizable) {
      _windowWidth = _clampWindowWidth(_windowWidth);
      _windowHeight = _clampWindowHeight(_windowHeight);
    }
    if (widget.draggable != old.draggable) {
      if (widget.draggable) {
        _scheduleOverlayInsert();
      } else {
        _removeOverlay();
      }
    } else if (_entry != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _entry?.markNeedsBuild();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _entry?.remove();
    _entry = null;
    super.dispose();
  }

  void _scheduleOverlayInsert() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.draggable && _entry == null) {
        _insertOverlay();
      }
    });
  }

  void _insertOverlay() {
    if (!mounted || _entry != null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    _pos = box.localToGlobal(Offset.zero);
    _palette = EguiScope.of(context);
    _entry = OverlayEntry(builder: _buildEntry);
    Overlay.of(context).insert(_entry!);
    setState(() {});
  }

  void _removeOverlay() {
    final hadEntry = _entry != null;
    _entry?.remove();
    _entry = null;
    _dragging = false;
    if (mounted && hadEntry) setState(() {});
  }

  void _onTap() {
    if (!widget.collapsible) return;
    _collapsed = !_collapsed;
    _markFrameNeedsBuild();
  }

  void _markFrameNeedsBuild() {
    if (_entry != null) {
      _entry!.markNeedsBuild();
    } else {
      setState(() {});
    }
  }

  void _onDragStart(DragStartDetails _) {
    _dragging = true;
    _markFrameNeedsBuild();
  }

  void _onDragUpdate(DragUpdateDetails d) {
    _pos += d.delta;
    _dragging = true;
    _markFrameNeedsBuild();
  }

  void _onDragEnd(DragEndDetails _) {
    _dragging = false;
    _markFrameNeedsBuild();
  }

  double _initialWindowWidth() {
    final fallback = widget.maxWidth.isFinite ? widget.maxWidth : 300.0;
    return _clampWindowWidth(widget.initialWidth ?? fallback);
  }

  double _initialWindowHeight() {
    final fallback = widget.maxHeight.isFinite
        ? widget.maxHeight
        : _kWindowDefaultResizableHeight;
    return _clampWindowHeight(widget.initialHeight ?? fallback);
  }

  double _clampWindowWidth(double width) {
    final minW = math.min(widget.minWidth, widget.maxWidth);
    return width.clamp(minW, widget.maxWidth).toDouble();
  }

  double _clampWindowHeight(double height, [double? effectiveMaxHeight]) {
    final maxH = effectiveMaxHeight ?? widget.maxHeight;
    final minH = maxH.isFinite
        ? math.min(widget.minHeight, maxH)
        : widget.minHeight;
    return height.clamp(minH, maxH).toDouble();
  }

  double _effectiveMaxHeight(BuildContext ctx) {
    final screenH = MediaQuery.of(ctx).size.height;
    final screenMax = math.max(0.0, screenH - 32);
    return widget.maxHeight.isFinite
        ? math.min(widget.maxHeight, screenMax)
        : screenMax;
  }

  void _onResizeStart(DragStartDetails _) {
    _resizing = true;
    _markFrameNeedsBuild();
  }

  void _onResizeUpdate(DragUpdateDetails d) {
    _windowWidth = _clampWindowWidth(_windowWidth + d.delta.dx);
    final effectiveMaxH = _entry != null ? _effectiveMaxHeight(context) : null;
    _windowHeight = _clampWindowHeight(
      _windowHeight + d.delta.dy,
      effectiveMaxH,
    );
    _markFrameNeedsBuild();
  }

  void _onResizeEnd(DragEndDetails _) {
    _resizing = false;
    _markFrameNeedsBuild();
  }

  // Built inside the Overlay — full-screen, never clipped.
  Widget _buildEntry(BuildContext ctx) {
    return Positioned(
      left: _pos.dx,
      top: _pos.dy,
      child: Material(
        color: Colors.transparent,
        textStyle: _palette.textSt,
        child: EguiScope(
          palette: _palette,
          child: _buildFrame(_palette, effectiveMaxH: _effectiveMaxHeight(ctx)),
        ),
      ),
    );
  }

  Widget _buildFrame(EguiPalette p, {double? effectiveMaxH}) {
    final maxH = effectiveMaxH ?? widget.maxHeight;
    final resizable = widget.resizable;
    final frameWidth = resizable ? _clampWindowWidth(_windowWidth) : null;
    final minFrameHeight = maxH.isFinite
        ? math.min(widget.minHeight, maxH)
        : widget.minHeight;
    final frameHeight = resizable
        ? _windowHeight.clamp(minFrameHeight, maxH).toDouble()
        : null;
    final scrollable = maxH.isFinite && !_collapsed && !resizable;
    Widget content = Padding(
      padding: widget.contentPadding,
      child: widget.child,
    );
    if (scrollable) {
      content = RawScrollbar(
        controller: _scrollController,
        thumbVisibility: true,
        trackVisibility: false,
        radius: Radius.zero,
        thickness: 10,
        thumbColor: p.widgetHov,
        child: SingleChildScrollView(
          controller: _scrollController,
          child: content,
        ),
      );
    }
    if (resizable && !_collapsed) {
      content = ClipRect(child: content);
    }

    Widget titleBar = DecoratedBox(
      decoration: BoxDecoration(
        color: _dragging ? p.widgetHov : p.widgetBg,
        borderRadius: BorderRadius.vertical(
          top: const Radius.circular(3),
          bottom: _collapsed ? const Radius.circular(3) : Radius.zero,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.collapsible) ...[
              _TriArrow(
                direction: _collapsed ? _TriDir.right : _TriDir.down,
                color: p.heading,
              ),
              const SizedBox(width: 4),
            ],
            Text(widget.title, style: p.textSt.copyWith(color: p.heading)),
          ],
        ),
      ),
    );

    if (widget.draggable || widget.collapsible) {
      titleBar = MouseRegion(
        cursor: widget.draggable
            ? (_dragging
                  ? SystemMouseCursors.grabbing
                  : SystemMouseCursors.grab)
            : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onTap,
          onPanStart: widget.draggable ? _onDragStart : null,
          onPanUpdate: widget.draggable ? _onDragUpdate : null,
          onPanEnd: widget.draggable ? _onDragEnd : null,
          child: titleBar,
        ),
      );
    }

    final active = _dragging || _resizing;
    final body = DecoratedBox(
      decoration: BoxDecoration(
        color: p.panelBg,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: active ? p.borderHov : p.border),
        boxShadow: p.shadows
            ? [
                BoxShadow(
                  color: const Color(0x99000000),
                  blurRadius: active ? 28 : 18,
                  offset: active ? const Offset(0, 14) : const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisSize: resizable && !_collapsed
            ? MainAxisSize.max
            : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titleBar,
          if (!_collapsed) ...[
            Divider(height: 1, thickness: 1, color: p.separator),
            if (resizable)
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: content),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: _WindowResizeHandle(
                        key: _kWindowResizeHandleKey,
                        palette: p,
                        active: _resizing,
                        onPanStart: _onResizeStart,
                        onPanUpdate: _onResizeUpdate,
                        onPanEnd: _onResizeEnd,
                      ),
                    ),
                  ],
                ),
              )
            else
              scrollable ? Flexible(child: content) : content,
          ],
        ],
      ),
    );

    if (resizable) {
      return SizedBox(
        width: frameWidth,
        height: _collapsed ? null : frameHeight,
        child: body,
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth, maxHeight: maxH),
      child: body,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Once hoisted into the Overlay, vanish from the original tree position.
    if (_entry != null) return const SizedBox.shrink();
    // Non-draggable, or first frame before overlay is ready.
    return _buildFrame(EguiScope.of(context));
  }
}

class _WindowResizeHandle extends StatefulWidget {
  const _WindowResizeHandle({
    super.key,
    required this.palette,
    required this.active,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
  });

  final EguiPalette palette;
  final bool active;
  final GestureDragStartCallback onPanStart;
  final GestureDragUpdateCallback onPanUpdate;
  final GestureDragEndCallback onPanEnd;

  @override
  State<_WindowResizeHandle> createState() => _WindowResizeHandleState();
}

class _WindowResizeHandleState extends State<_WindowResizeHandle> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final color = widget.active || _hovered ? p.borderHov : p.border;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeDownRight,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: widget.onPanStart,
        onPanUpdate: widget.onPanUpdate,
        onPanEnd: widget.onPanEnd,
        child: SizedBox(
          width: _kWindowResizeHandleSize,
          height: _kWindowResizeHandleSize,
          child: CustomPaint(painter: _WindowResizeHandlePainter(color)),
        ),
      ),
    );
  }
}

class _WindowResizeHandlePainter extends CustomPainter {
  const _WindowResizeHandlePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final inset = 3.0 + i * 4.0;
      canvas.drawLine(
        Offset(size.width - inset, size.height),
        Offset(size.width, size.height - inset),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WindowResizeHandlePainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// Muted status / info text, rendered in the sub-text color at reduced opacity.
///
/// ```dart
/// EguiStatusText('60 fps')
/// EguiStatusText('vram: 1.2 GB')
/// EguiStatusText('theme: ${palette.name}')
/// ```
class EguiStatusText extends StatelessWidget {
  const EguiStatusText(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    return Text(
      text,
      style: p.subSt.copyWith(color: p.subText.withAlpha(0x88)),
    );
  }
}

/// An inline, expandable HSV color picker.
///
/// The collapsed row shows a labeled color swatch. Tapping expands an
/// HSV picker: saturation/value square, hue bar, optional alpha bar,
/// and a read-only hex display.
///
/// ```dart
/// EguiColorPicker(
///   label: 'Albedo',
///   color: _albedo,
///   onChanged: (c) => setState(() => _albedo = c),
/// )
/// ```
class EguiColorPicker extends StatefulWidget {
  const EguiColorPicker({
    super.key,
    this.label,
    required this.color,
    required this.onChanged,
    this.showAlpha = false,
    this.tooltip,
  });

  final String? label;
  final Color color;
  final ValueChanged<Color> onChanged;
  final bool showAlpha;
  final String? tooltip;

  @override
  State<EguiColorPicker> createState() => _EguiColorPickerState();
}

class _EguiColorPickerState extends State<EguiColorPicker> {
  bool _open = false;
  bool _editing = false;
  bool _syncAfterEdit = false;
  late double _h, _s, _v, _a;

  @override
  void initState() {
    super.initState();
    _syncFromWidget();
  }

  @override
  void didUpdateWidget(EguiColorPicker old) {
    super.didUpdateWidget(old);
    if (widget.color != old.color || widget.showAlpha != old.showAlpha) {
      if (_editing) {
        _syncAfterEdit = true;
      } else {
        _syncFromWidget();
      }
    }
  }

  void _syncFromWidget() {
    final hsv = HSVColor.fromColor(widget.color);
    _h = hsv.hue;
    _s = hsv.saturation;
    _v = hsv.value;
    _a = widget.showAlpha ? hsv.alpha : 1.0;
  }

  Color get _current => HSVColor.fromAHSV(_a, _h, _s, _v).toColor();

  void _emit() => widget.onChanged(_current);

  void _beginEdit() {
    _editing = true;
  }

  void _endEdit() {
    if (!_editing) return;
    _editing = false;
    if (_syncAfterEdit) {
      _syncAfterEdit = false;
      setState(_syncFromWidget);
    }
  }

  void _updateSV(Offset local, double size) {
    setState(() {
      _s = (local.dx / size).clamp(0.0, 1.0);
      _v = (1.0 - local.dy / size).clamp(0.0, 1.0);
    });
    _emit();
  }

  void _updateHue(Offset local, double width) {
    setState(() => _h = (local.dx / width * 360).clamp(0.0, 360.0));
    _emit();
  }

  void _updateAlpha(Offset local, double width) {
    setState(() => _a = (local.dx / width).clamp(0.0, 1.0));
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    const barH = 12.0;
    const r = 2.0;

    final c = _current;
    String hexChannel(double channel) {
      final value = (channel * 255.0).round().clamp(0, 255).toInt();
      return value.toRadixString(16).padLeft(2, '0');
    }

    final hexR = hexChannel(c.r);
    final hexG = hexChannel(c.g);
    final hexB = hexChannel(c.b);
    final hex = widget.showAlpha
        ? '#${hexChannel(c.a)}$hexR$hexG$hexB'.toUpperCase()
        : '#$hexR$hexG$hexB'.toUpperCase();

    final swatchBar = Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        border: Border.all(color: _open ? p.sliderFill : p.border),
        color: _current,
      ),
    );

    final header = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => setState(() => _open = !_open),
        child: SizedBox(
          height: p.rowHeight,
          child: widget.label != null
              ? Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.label!,
                        style: p.subSt,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(child: swatchBar),
                  ],
                )
              : swatchBar,
        ),
      ),
    );

    if (!_open) return _withTooltip(widget.tooltip, header);

    return AnimatedSize(
      duration: const Duration(milliseconds: 100),
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          const SizedBox(height: 4),

          LayoutBuilder(
            builder: (_, constraints) {
              final sz = constraints.maxWidth;
              return AspectRatio(
                aspectRatio: 1,
                child: GestureDetector(
                  onPanStart: (d) {
                    _beginEdit();
                    _updateSV(d.localPosition, sz);
                  },
                  onPanUpdate: (d) => _updateSV(d.localPosition, sz),
                  onPanEnd: (_) => _endEdit(),
                  onPanCancel: _endEdit,
                  onTapDown: (d) {
                    _beginEdit();
                    _updateSV(d.localPosition, sz);
                    _endEdit();
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(r),
                    child: CustomPaint(
                      painter: _SVPainter(hue: _h, saturation: _s, value: _v),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 4),

          LayoutBuilder(
            builder: (_, constraints) {
              final w = constraints.maxWidth;
              return GestureDetector(
                onPanStart: (d) {
                  _beginEdit();
                  _updateHue(d.localPosition, w);
                },
                onPanUpdate: (d) => _updateHue(d.localPosition, w),
                onPanEnd: (_) => _endEdit(),
                onPanCancel: _endEdit,
                onTapDown: (d) {
                  _beginEdit();
                  _updateHue(d.localPosition, w);
                  _endEdit();
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(r),
                  child: SizedBox(
                    height: barH,
                    child: CustomPaint(
                      painter: _HuePainter(hue: _h),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              );
            },
          ),

          if (widget.showAlpha) ...[
            const SizedBox(height: 4),
            LayoutBuilder(
              builder: (_, constraints) {
                final w = constraints.maxWidth;
                return GestureDetector(
                  onPanStart: (d) {
                    _beginEdit();
                    _updateAlpha(d.localPosition, w);
                  },
                  onPanUpdate: (d) => _updateAlpha(d.localPosition, w),
                  onPanEnd: (_) => _endEdit(),
                  onPanCancel: _endEdit,
                  onTapDown: (d) {
                    _beginEdit();
                    _updateAlpha(d.localPosition, w);
                    _endEdit();
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(r),
                    child: SizedBox(
                      height: barH,
                      child: CustomPaint(
                        painter: _AlphaPainter(
                          color: HSVColor.fromAHSV(1, _h, _s, _v).toColor(),
                          alpha: _a,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],

          const SizedBox(height: 4),

          Container(
            height: p.rowHeight,
            decoration: BoxDecoration(
              color: p.widgetBg,
              borderRadius: BorderRadius.circular(r),
              border: Border.all(color: p.border),
            ),
            alignment: Alignment.center,
            child: Text(hex, style: p.textSt.copyWith(color: p.subText)),
          ),
          const SizedBox(height: 2),
        ],
      ),
    );
  }
}

class _SVPainter extends CustomPainter {
  _SVPainter({
    required this.hue,
    required this.saturation,
    required this.value,
  });
  final double hue;
  final double saturation;
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()..color = HSVColor.fromAHSV(1, hue, 1, 1).toColor(),
    );

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
        ).createShader(rect),
    );

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0xFF000000)],
        ).createShader(rect),
    );

    final dx = saturation * size.width;
    final dy = (1 - value) * size.height;
    canvas.drawCircle(
      Offset(dx, dy),
      5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      Offset(dx, dy),
      3.5,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_SVPainter old) =>
      old.hue != hue || old.saturation != saturation || old.value != value;
}

class _HuePainter extends CustomPainter {
  _HuePainter({required this.hue});
  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFFF0000),
            Color(0xFFFFFF00),
            Color(0xFF00FF00),
            Color(0xFF00FFFF),
            Color(0xFF0000FF),
            Color(0xFFFF00FF),
            Color(0xFFFF0000),
          ],
        ).createShader(Offset.zero & size),
    );

    final x = (hue / 360 * size.width).clamp(1.5, size.width - 1.5);
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(x - 1.5, 0, 3, size.height),
      const Radius.circular(1),
    );
    canvas.drawRRect(
      bar,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      bar,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );
  }

  @override
  bool shouldRepaint(_HuePainter old) => old.hue != hue;
}

class _AlphaPainter extends CustomPainter {
  _AlphaPainter({required this.color, required this.alpha});
  final Color color;
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 4.0;
    final rows = (size.height / cell).ceil();
    final cols = (size.width / cell).ceil();
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        canvas.drawRect(
          Rect.fromLTWH(
            col * cell,
            row * cell,
            math.min(cell, size.width - col * cell),
            math.min(cell, size.height - row * cell),
          ),
          Paint()
            ..color = (row + col).isEven
                ? const Color(0xFFCCCCCC)
                : const Color(0xFF888888),
        );
      }
    }

    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [color.withAlpha(0), color],
        ).createShader(rect),
    );

    final x = (alpha * size.width).clamp(1.5, size.width - 1.5);
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(x - 1.5, 0, 3, size.height),
      const Radius.circular(1),
    );
    canvas.drawRRect(
      bar,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      bar,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );
  }

  @override
  bool shouldRepaint(_AlphaPainter old) =>
      old.color != color || old.alpha != alpha;
}

/// A row of toggle buttons for switching between all built-in palettes.
///
/// ```dart
/// EguiThemeChooser(
///   current: _palette,
///   onChanged: (p) => setState(() => _palette = p),
/// )
/// ```
class EguiThemeChooser extends StatelessWidget {
  const EguiThemeChooser({
    super.key,
    required this.current,
    required this.onChanged,
  });

  final EguiPalette current;
  final ValueChanged<EguiPalette> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 3,
      runSpacing: 3,
      children: EguiPalette.values
          .map(
            (p) => EguiButton(
              label: p.name,
              toggled: p == current,
              onPressed: () => onChanged(p),
            ),
          )
          .toList(),
    );
  }
}

// Grab-zone thickness for resize handles (wider than the 1px visual line).
const double _kDockGrab = 5.0;

/// Configuration for a top-docked bar in [EguiDockLayout].
///
/// The bar shrinks to fit its child unless [resizable] is `true`, in which
/// case a drag handle appears at its bottom edge and [initialHeight] (or
/// [minHeight] if omitted) becomes the starting height.
class EguiTopPanel {
  const EguiTopPanel({
    required this.child,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 8,
      vertical: 4,
    ),
    this.resizable = false,
    this.minHeight = 20.0,
    this.maxHeight = 400.0,
    this.initialHeight,
  });

  final Widget child;
  final EdgeInsetsGeometry contentPadding;
  final bool resizable;
  final double minHeight;
  final double maxHeight;

  /// Starting height when [resizable] is `true`. Defaults to [minHeight].
  final double? initialHeight;
}

/// Configuration for a bottom-docked bar in [EguiDockLayout].
///
/// Mirrors [EguiTopPanel] but anchored to the bottom edge.
class EguiBottomPanel {
  const EguiBottomPanel({
    required this.child,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 8,
      vertical: 4,
    ),
    this.resizable = false,
    this.minHeight = 20.0,
    this.maxHeight = 400.0,
    this.initialHeight,
  });

  final Widget child;
  final EdgeInsetsGeometry contentPadding;
  final bool resizable;
  final double minHeight;
  final double maxHeight;
  final double? initialHeight;
}

/// Configuration for a left-docked sidebar in [EguiDockLayout].
///
/// By default the panel is resizable. Set [collapsible] to `true` to show a
/// small toggle arrow on the divider that animates the panel closed.
class EguiLeftPanel {
  const EguiLeftPanel({
    required this.child,
    this.contentPadding = const EdgeInsets.all(8),
    this.initialWidth = 220.0,
    this.minWidth = 60.0,
    this.maxWidth = 600.0,
    this.resizable = true,
    this.collapsible = false,
    this.initiallyExpanded = true,
  });

  final Widget child;
  final EdgeInsetsGeometry contentPadding;
  final double initialWidth;
  final double minWidth;
  final double maxWidth;
  final bool resizable;
  final bool collapsible;
  final bool initiallyExpanded;
}

/// Configuration for a right-docked sidebar in [EguiDockLayout].
///
/// Mirrors [EguiLeftPanel] but anchored to the right edge.
class EguiRightPanel {
  const EguiRightPanel({
    required this.child,
    this.contentPadding = const EdgeInsets.all(8),
    this.initialWidth = 260.0,
    this.minWidth = 60.0,
    this.maxWidth = 600.0,
    this.resizable = true,
    this.collapsible = false,
    this.initiallyExpanded = true,
  });

  final Widget child;
  final EdgeInsetsGeometry contentPadding;
  final double initialWidth;
  final double minWidth;
  final double maxWidth;
  final bool resizable;
  final bool collapsible;
  final bool initiallyExpanded;
}

/// Docking layout container mirroring Rust egui's panel system.
///
/// Positions up to four docked panels — [top], [bottom], [left], [right] —
/// around a [center] widget. All panels are optional; [center] always fills
/// the remaining space. Side panels support drag-to-resize and optional
/// animated collapse.
///
/// ```dart
/// EguiScope(
///   palette: EguiPalette.mocha,
///   child: EguiDockLayout(
///     top: EguiTopPanel(child: MyToolbar()),
///     left: EguiLeftPanel(
///       child: MySceneTree(),
///       initialWidth: 220,
///       collapsible: true,
///     ),
///     right: EguiRightPanel(child: MyInspector()),
///     bottom: EguiBottomPanel(child: MyConsole(), resizable: true),
///     center: MyViewport(),
///   ),
/// )
/// ```
class EguiDockLayout extends StatefulWidget {
  const EguiDockLayout({
    super.key,
    this.top,
    this.bottom,
    this.left,
    this.right,
    required this.center,
  });

  final EguiTopPanel? top;
  final EguiBottomPanel? bottom;
  final EguiLeftPanel? left;
  final EguiRightPanel? right;
  final Widget center;

  @override
  State<EguiDockLayout> createState() => _EguiDockLayoutState();
}

class _EguiDockLayoutState extends State<EguiDockLayout> {
  late double _leftWidth;
  late double _rightWidth;
  late double _topHeight;
  late double _bottomHeight;
  late bool _leftExpanded;
  late bool _rightExpanded;

  @override
  void initState() {
    super.initState();
    _leftWidth = widget.left?.initialWidth ?? 220;
    _rightWidth = widget.right?.initialWidth ?? 260;
    _topHeight = widget.top?.initialHeight ?? widget.top?.minHeight ?? 40;
    _bottomHeight =
        widget.bottom?.initialHeight ?? widget.bottom?.minHeight ?? 40;
    _leftExpanded = widget.left?.initiallyExpanded ?? true;
    _rightExpanded = widget.right?.initiallyExpanded ?? true;
  }

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final top = widget.top;
    final bottom = widget.bottom;
    final left = widget.left;
    final right = widget.right;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (top != null) ...[
          _DockBar(
            height: top.resizable ? _topHeight : null,
            padding: top.contentPadding,
            palette: p,
            child: top.child,
          ),
          _DockHandle(
            axis: Axis.horizontal,
            palette: p,
            onDelta: top.resizable
                ? (d) => setState(() {
                    _topHeight = (_topHeight + d).clamp(
                      top.minHeight,
                      top.maxHeight,
                    );
                  })
                : null,
          ),
        ],

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (left != null) ...[
                _DockSide(
                  width: _leftWidth,
                  expanded: _leftExpanded,
                  padding: left.contentPadding,
                  palette: p,
                  alignLeft: true,
                  child: left.child,
                ),
                _DockHandle(
                  axis: Axis.vertical,
                  palette: p,
                  onDelta: (left.resizable && _leftExpanded)
                      ? (d) => setState(() {
                          _leftWidth = (_leftWidth + d).clamp(
                            left.minWidth,
                            left.maxWidth,
                          );
                        })
                      : null,
                  collapsible: left.collapsible,
                  expanded: _leftExpanded,
                  collapseArrow: _leftExpanded ? _TriDir.left : _TriDir.right,
                  onToggle: left.collapsible
                      ? () => setState(() => _leftExpanded = !_leftExpanded)
                      : null,
                ),
              ],

              Expanded(child: widget.center),

              if (right != null) ...[
                _DockHandle(
                  axis: Axis.vertical,
                  palette: p,
                  onDelta: (right.resizable && _rightExpanded)
                      ? (d) => setState(() {
                          _rightWidth = (_rightWidth - d).clamp(
                            right.minWidth,
                            right.maxWidth,
                          );
                        })
                      : null,
                  collapsible: right.collapsible,
                  expanded: _rightExpanded,
                  collapseArrow: _rightExpanded ? _TriDir.right : _TriDir.left,
                  onToggle: right.collapsible
                      ? () => setState(() => _rightExpanded = !_rightExpanded)
                      : null,
                ),
                _DockSide(
                  width: _rightWidth,
                  expanded: _rightExpanded,
                  padding: right.contentPadding,
                  palette: p,
                  alignLeft: false,
                  child: right.child,
                ),
              ],
            ],
          ),
        ),

        if (bottom != null) ...[
          _DockHandle(
            axis: Axis.horizontal,
            palette: p,
            onDelta: bottom.resizable
                ? (d) => setState(() {
                    _bottomHeight = (_bottomHeight - d).clamp(
                      bottom.minHeight,
                      bottom.maxHeight,
                    );
                  })
                : null,
          ),
          _DockBar(
            height: bottom.resizable ? _bottomHeight : null,
            padding: bottom.contentPadding,
            palette: p,
            child: bottom.child,
          ),
        ],
      ],
    );
  }
}

/// Top / bottom docked bar. Height is unconstrained (shrink-wraps) unless
/// [height] is provided (resizable mode).
class _DockBar extends StatelessWidget {
  const _DockBar({
    required this.child,
    required this.padding,
    required this.palette,
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EguiPalette palette;
  final double? height;

  @override
  Widget build(BuildContext context) {
    Widget body = ColoredBox(
      color: palette.panelBg,
      child: Padding(padding: padding, child: child),
    );
    if (height != null) {
      body = SizedBox(height: height, child: body);
    }
    return body;
  }
}

/// Left / right docked sidebar. Animates between [width] and zero when
/// [expanded] changes. [OverflowBox] keeps content at its natural width
/// during the animation so text never wraps mid-collapse.
class _DockSide extends StatelessWidget {
  const _DockSide({
    required this.child,
    required this.width,
    required this.expanded,
    required this.padding,
    required this.palette,
    required this.alignLeft,
  });

  final Widget child;
  final double width;
  final bool expanded;
  final EdgeInsetsGeometry padding;
  final EguiPalette palette;
  final bool alignLeft;

  @override
  Widget build(BuildContext context) {
    final align = alignLeft ? Alignment.centerLeft : Alignment.centerRight;
    return ClipRect(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        alignment: align,
        child: SizedBox(
          width: expanded ? width : 0,
          child: OverflowBox(
            maxWidth: width,
            alignment: align,
            child: SizedBox(
              width: width,
              child: ColoredBox(
                color: palette.panelBg,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Resize / collapse handle drawn between two docked regions.
///
/// For [Axis.vertical] handles (between left/right panels and the center),
/// an optional collapse toggle button is overlaid at the midpoint.
class _DockHandle extends StatefulWidget {
  const _DockHandle({
    required this.axis,
    required this.palette,
    this.onDelta,
    this.collapsible = false,
    this.expanded = true,
    this.collapseArrow,
    this.onToggle,
  });

  /// [Axis.horizontal] → horizontal line, drag up/down.
  /// [Axis.vertical]   → vertical line, drag left/right.
  final Axis axis;
  final EguiPalette palette;

  /// Called with the drag delta along the resize axis. `null` = non-resizable.
  final ValueChanged<double>? onDelta;

  final bool collapsible;
  final bool expanded;
  final _TriDir? collapseArrow;
  final VoidCallback? onToggle;

  @override
  State<_DockHandle> createState() => _DockHandleState();
}

class _DockHandleState extends State<_DockHandle> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final isH = widget.axis == Axis.horizontal;
    final canResize = widget.onDelta != null;
    final interactive = canResize || widget.collapsible;

    final line = Container(
      width: isH ? double.infinity : 1,
      height: isH ? 1 : double.infinity,
      color: _hovered && canResize ? p.borderHov : p.border,
    );

    Widget body = SizedBox(
      width: isH ? double.infinity : _kDockGrab,
      height: isH ? _kDockGrab : double.infinity,
      child: Center(child: line),
    );

    if (interactive) {
      body = MouseRegion(
        cursor: canResize
            ? (isH
                  ? SystemMouseCursors.resizeRow
                  : SystemMouseCursors.resizeColumn)
            : MouseCursor.defer,
        onEnter: canResize ? (_) => setState(() => _hovered = true) : null,
        onExit: canResize ? (_) => setState(() => _hovered = false) : null,
        child: GestureDetector(
          onPanUpdate: canResize
              ? (d) => widget.onDelta!(isH ? d.delta.dy : d.delta.dx)
              : null,
          child: body,
        ),
      );
    }

    if (!isH && widget.collapsible && widget.collapseArrow != null) {
      body = SizedBox(
        width: _kDockGrab,
        height: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            body,
            Center(
              child: _DockCollapseBtn(
                direction: widget.collapseArrow!,
                palette: p,
                onTap: widget.onToggle,
              ),
            ),
          ],
        ),
      );
    }

    return body;
  }
}

/// Small arrow button shown in the center of a collapsible dock divider.
class _DockCollapseBtn extends StatefulWidget {
  const _DockCollapseBtn({
    required this.direction,
    required this.palette,
    this.onTap,
  });

  final _TriDir direction;
  final EguiPalette palette;
  final VoidCallback? onTap;

  @override
  State<_DockCollapseBtn> createState() => _DockCollapseBtnState();
}

class _DockCollapseBtnState extends State<_DockCollapseBtn> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 10,
          height: 16,
          decoration: BoxDecoration(
            color: _hovered ? p.widgetHov : p.widgetBg,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Center(
            child: _TriArrow(direction: widget.direction, color: p.subText),
          ),
        ),
      ),
    );
  }
}
