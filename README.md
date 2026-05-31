<div align="center">
  <img src="https://raw.githubusercontent.com/vento007/flutter-egui/main/media/image.png" alt="egui Flutter widget showcase" width="860"/>
</div>

<h1 align="center">egui for Flutter</h1>

<p align="center">
  <a href="https://pub.dev/packages/egui">
    <img src="https://img.shields.io/pub/v/egui.svg" alt="Pub">
  </a>
  <a href="https://github.com/vento007/flutter-egui">
    <img src="https://img.shields.io/github/stars/vento007/flutter-egui.svg?style=flat&logo=github&colorB=deeppink&label=stars" alt="Star on GitHub">
  </a>
  <a href="https://opensource.org/licenses/MIT">
    <img src="https://img.shields.io/badge/license-MIT-purple.svg" alt="License: MIT">
  </a>
  <a href="https://flutter.dev/">
    <img src="https://img.shields.io/badge/flutter-website-deepskyblue.svg" alt="Flutter Website">
  </a>
  <img src="https://img.shields.io/badge/dart-3.8.1%2B-blue.svg" alt="Dart Version">
  <img src="https://img.shields.io/badge/flutter-3.0.0%2B-blue.svg" alt="Flutter Version">
  <img src="https://img.shields.io/badge/platform-android%20|%20ios%20|%20web%20|%20windows%20|%20macos%20|%20linux-blue.svg" alt="Platform Support">
  <a href="https://github.com/vento007/flutter-egui/issues">
    <img src="https://img.shields.io/github/issues/vento007/flutter-egui.svg" alt="Open Issues">
  </a>
  <a href="https://github.com/vento007/flutter-egui/pulls">
    <img src="https://img.shields.io/github/issues-pr/vento007/flutter-egui.svg" alt="Pull Requests">
  </a>
  <a href="https://github.com/vento007/flutter-egui/graphs/contributors">
    <img src="https://img.shields.io/github/contributors/vento007/flutter-egui.svg" alt="Contributors">
  </a>
  <img src="https://img.shields.io/github/last-commit/vento007/flutter-egui.svg" alt="Last Commit">
</p>

A Flutter widget kit mirroring the compact immediate-mode style of Rust's [egui](https://github.com/emilk/egui). Dark-mode-first, compact, and built for inspector panels, debug overlays, editor tools, and game-engine style interfaces.

---

## Features

- Compact, pixel-dense widgets that look at home in game-engine overlays, dev tools, and debug UIs
- Four Catppuccin themes out of the box: Mocha, Macchiato, Frappé, Latte (light)
- Custom palette support via `EguiPalette`
- ProggyVector bitmap font bundled — swap any font at runtime without rebuilding
- Draggable/collapsible windows, inspector columns, and docked panel layouts
- Inputs, tables, plots, sparklines, tree views, and an inline HSV color picker
- Custom controls styled independently from Material and Cupertino widgets

## Widget catalogue

| Widget | Description |
|---|---|
| `EguiButton` | Push button with toggled/active state |
| `EguiSlider` | Drag-to-change slider with label and value |
| `EguiDragValue` | Inline number field — drag to scrub, tap to type |
| `EguiNumberInput` | Integer spinner with explicit minus/plus buttons |
| `EguiVec2` / `EguiVec3` | Paired drag-value fields for 2D/3D vectors |
| `EguiProgressBar` | Read-only fill bar with optional value label |
| `EguiSparkline` | Mini line chart for time-series data |
| `EguiPlot` / `EguiSeries` | XY line chart with grid, labels, and legend |
| `EguiCheckbox` | Compact checkbox |
| `EguiToggle` | Sliding on/off switch |
| `EguiRadio` / `EguiRadioGroup` | Single-select radio buttons |
| `EguiCombo` | Compact dropdown with prev/next arrows |
| `EguiTextField` | Single-line text input |
| `EguiColorPicker` | Expandable HSV color picker with optional alpha |
| `EguiLabel` | Plain and key/value row labels |
| `EguiSeparator` | Horizontal rule with optional label |
| `EguiSection` | Collapsible group with heading and divider |
| `EguiTree` / `EguiTreeNode` | Collapsible hierarchy/tree rows |
| `EguiTable` | Headered table with selectable rows |
| `EguiScrollArea` | Egui-styled scroll area with thin scrollbar |
| `EguiTabBar` | Compact tab strip with content panels |
| `EguiPane` | Collapsible titled panel for use inside `EguiColumn` |
| `EguiColumn` | Draggable inspector column — stacks panes, auto-scrolls |
| `EguiWindow` | Standalone floating window — draggable, collapsible |
| `EguiPanel` | Bare floating panel (no title bar) |
| `EguiDockLayout` | Top/bottom/left/right docked panel layout |
| `EguiStatusText` | Single-line status/info bar |
| `EguiThemeChooser` | Built-in palette picker |

## Getting started

Add to your `pubspec.yaml`:

```yaml
dependencies:
  egui: ^0.1.2
```

Wrap your UI in `EguiScope` to provide the active theme to all descendant widgets:

```dart
import 'package:egui/egui.dart';

EguiScope(
  palette: EguiPalette.mocha,
  child: YourWidget(),
)
```

## Usage

### Basic inspector panel

```dart
EguiScope(
  palette: EguiPalette.mocha,
  child: EguiWindow(
    title: 'Inspector',
    collapsible: true,
    draggable: true,
    maxWidth: 260,
    child: Padding(
      padding: EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EguiSlider(
            label: 'Opacity',
            value: opacity,
            min: 0, max: 1,
            valueLabel: opacity.toStringAsFixed(2),
            onChanged: (v) => setState(() => opacity = v),
          ),
          EguiCheckbox(
            label: 'Visible',
            value: visible,
            onChanged: (v) => setState(() => visible = v),
          ),
        ],
      ),
    ),
  ),
)
```

### Inspector column (multiple collapsible panes)

```dart
EguiColumn(
  maxWidth: 260,
  children: [
    EguiPane(
      title: 'Transform',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EguiVec3(
            x: px, y: py, z: pz,
            speed: 0.05,
            onChanged: (x, y, z) => setState(() { px = x; py = y; pz = z; }),
          ),
        ],
      ),
    ),
    EguiPane(
      title: 'Material',
      child: EguiSlider(
        label: 'Roughness', value: roughness,
        min: 0, max: 1, valueLabel: roughness.toStringAsFixed(2),
        onChanged: (v) => setState(() => roughness = v),
      ),
    ),
  ],
)
```

When a pane collapses, the panes below slide up automatically.

### Floating canvas window

`EguiWindow` can host any Flutter widget. For canvas-style content such as `InfinityCanvas`, make the window resizable and give it explicit bounds:

```dart
EguiWindow(
  title: 'Node Graph',
  draggable: true,
  resizable: true,
  initialWidth: 900,
  initialHeight: 560,
  minWidth: 420,
  minHeight: 280,
  maxWidth: 1200,
  maxHeight: 800,
  contentPadding: EdgeInsets.zero,
  child: InfinityCanvas(
    controller: controller,
    enableCulling: true,
    layers: [
      CanvasLayer.positionedItems(
        id: 'nodes',
        items: nodes,
      ),
    ],
  ),
)
```

### Docked editor layout

```dart
EguiDockLayout(
  top: EguiTopPanel(child: toolbar),
  left: EguiLeftPanel(
    initialWidth: 220,
    collapsible: true,
    child: sceneTree,
  ),
  right: EguiRightPanel(child: inspector),
  bottom: EguiBottomPanel(
    resizable: true,
    initialHeight: 140,
    child: console,
  ),
  center: viewport,
)
```

### Tables, plots, and color

```dart
EguiScrollArea(
  maxHeight: 160,
  child: EguiTable(
    columns: const ['Name', 'Type', 'State'],
    rows: rows,
    selectedRow: selected,
    onRowTap: (i) => setState(() => selected = i),
  ),
)

EguiPlot(
  height: 120,
  yMin: 0,
  series: [
    EguiSeries(name: 'FPS', points: fpsPoints),
    EguiSeries(name: 'Frame ms', points: frameMsPoints),
  ],
)

EguiColorPicker(
  label: 'Albedo',
  color: albedo,
  onChanged: (c) => setState(() => albedo = c),
)
```

### Theming

Switch theme at runtime by changing the palette passed to `EguiScope`:

```dart
EguiScope(
  palette: _palette,           // EguiPalette.mocha / .macchiato / .frappe / .latte
  child: ...
)
```

Switch to any font family registered by your app without rebuilding:

```dart
final palette = EguiPalette.mocha.withFont('MyInspectorFont', fontSize: 13);
```

Build a custom palette:

```dart
const myPalette = EguiPalette(
  name: 'My Theme',
  panelBg:   Color(0xEF1a1a2e),
  widgetBg:  Color(0xFF16213e),
  widgetHov: Color(0xFF0f3460),
  widgetPrs: Color(0xFF533483),
  sliderFill: Color(0xFFe94560),
  sliderHov:  Color(0xFFff6b81),
  text:      Color(0xFFe0e0e0),
  subText:   Color(0xFF9e9e9e),
  border:    Color(0xFF2a2a4a),
  borderHov: Color(0xFF4a4a8a),
  separator: Color(0xFF1a1a3e),
  heading:   Color(0xFFe94560),
);
```

Disable window/panel drop shadows:

```dart
EguiPalette.mocha.withFont('Proggy', shadows: false)
// or in a const palette:
const EguiPalette(... shadows: false)
```

## Fonts

ProggyVector is bundled and registered as family `'Proggy'` — it's the default and requires no extra configuration. The example app uses the same default font. To use your own font, pass it via `EguiPalette.withFont` or set `fontFamily`/`fontSize` on a custom palette.

## Example

A full showcase is in the `example/` directory. From the repository root, run:

```sh
cd example && flutter run
```

There is also a docking-focused demo:

```sh
cd example && flutter run -t lib/dock_demo.dart
```

## License

MIT — see [LICENSE](LICENSE).

## Credits

This package is inspired by Rust's [egui](https://github.com/emilk/egui), but is not affiliated with or endorsed by the egui project.

It includes Catppuccin color palettes and bundles Proggy fonts. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for third-party credits and license notes.
