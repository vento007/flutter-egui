/// EguiDockLayout demo — run with:
///   flutter run -t lib/dock_demo.dart
library;

import 'package:egui/egui.dart';
import 'package:flutter/material.dart';

void main() => runApp(const _DockDemoApp());

class _DockDemoApp extends StatelessWidget {
  const _DockDemoApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'egui dock demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF89b4fa),
          brightness: Brightness.dark,
        ),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
      ),
      home: const _DockDemoPage(),
    );
  }
}

class _DockDemoPage extends StatefulWidget {
  const _DockDemoPage();
  @override
  State<_DockDemoPage> createState() => _DockDemoPageState();
}

class _DockDemoPageState extends State<_DockDemoPage> {
  EguiPalette _palette = EguiPalette.mocha;

  String? _selected;
  static const _nodes = ['World', 'Camera', 'Sun', 'Mesh_001', 'Mesh_002'];

  double _px = 0, _py = 0.5, _pz = -2;
  double _rx = 0, _ry = 0, _rz = 0;
  double _scale = 1;
  double _roughness = 0.4;
  double _metallic = 0.0;
  bool _castShadows = true;
  bool _visible = true;

  final List<String> _log = [
    'INFO  Scene loaded in 42 ms',
    'INFO  Renderer: Vulkan 1.3',
    'WARN  Mesh_002: no UV map',
    'INFO  Physics solver ready',
  ];

  String _f(double v) => v.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    return EguiScope(
      palette: _palette,
      child: EguiDockLayout(
        top: EguiTopPanel(child: _toolbar()),
        left: EguiLeftPanel(
          initialWidth: 200,
          collapsible: true,
          child: _sceneTree(),
        ),
        right: EguiRightPanel(
          initialWidth: 260,
          collapsible: true,
          child: _inspector(),
        ),
        bottom: EguiBottomPanel(
          resizable: true,
          initialHeight: 120,
          minHeight: 24,
          maxHeight: 300,
          child: _console(),
        ),
        center: _viewport(),
      ),
    );
  }

  Widget _toolbar() {
    final p = EguiScope.of(context);
    return Row(
      children: [
        Text('egui dock demo', style: p.textSt),
        const SizedBox(width: 12),
        EguiButton(
          label: 'Play',
          onPressed: () => setState(() => _log.add('INFO  Play pressed')),
        ),
        const SizedBox(width: 4),
        EguiButton(
          label: 'Pause',
          onPressed: () => setState(() => _log.add('INFO  Pause pressed')),
        ),
        const SizedBox(width: 4),
        EguiButton(
          label: 'Stop',
          onPressed: () => setState(() => _log.add('INFO  Stop pressed')),
        ),
        const Spacer(),
        EguiThemeChooser(
          current: _palette,
          onChanged: (p) => setState(() => _palette = p),
        ),
      ],
    );
  }

  Widget _sceneTree() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EguiSection(
          title: 'Scene',
          children: [
            for (final node in _nodes)
              _TreeRow(
                label: node,
                selected: _selected == node,
                onTap: () => setState(() => _selected = node),
              ),
          ],
        ),
      ],
    );
  }

  Widget _inspector() {
    final name = _selected ?? '—';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EguiPane(
          title: 'Transform  [$name]',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EguiLabel.row(label: 'Position', value: ''),
              EguiVec3(
                x: _px,
                y: _py,
                z: _pz,
                speed: 0.05,
                format: _f,
                onChanged: (x, y, z) => setState(() {
                  _px = x;
                  _py = y;
                  _pz = z;
                }),
              ),
              EguiLabel.row(label: 'Rotation', value: ''),
              EguiVec3(
                x: _rx,
                y: _ry,
                z: _rz,
                speed: 1.0,
                format: _f,
                onChanged: (x, y, z) => setState(() {
                  _rx = x;
                  _ry = y;
                  _rz = z;
                }),
              ),
              EguiSlider(
                label: 'Scale',
                value: _scale,
                min: 0.01,
                max: 10,
                valueLabel: _f(_scale),
                onChanged: (v) => setState(() => _scale = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        EguiPane(
          title: 'Material',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EguiSlider(
                label: 'Roughness',
                value: _roughness,
                min: 0,
                max: 1,
                valueLabel: _f(_roughness),
                onChanged: (v) => setState(() => _roughness = v),
              ),
              EguiSlider(
                label: 'Metallic',
                value: _metallic,
                min: 0,
                max: 1,
                valueLabel: _f(_metallic),
                onChanged: (v) => setState(() => _metallic = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        EguiPane(
          title: 'Object',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EguiCheckbox(
                label: 'Visible',
                value: _visible,
                onChanged: (v) => setState(() => _visible = v),
              ),
              EguiCheckbox(
                label: 'Cast Shadows',
                value: _castShadows,
                onChanged: (v) => setState(() => _castShadows = v),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _viewport() {
    final p = EguiScope.of(context);
    final bg = Color.lerp(
      p.panelBg.withAlpha(0xFF),
      const Color(0xFF000000),
      0.4,
    )!;
    return DecoratedBox(
      decoration: BoxDecoration(color: bg),
      child: Center(
        child: Text(
          '[ 3D VIEWPORT ]',
          style: TextStyle(
            fontFamily: p.fontFamily,
            fontSize: p.fontSize + 0.5,
            color: const Color(0x33FFFFFF),
            letterSpacing: 3,
          ),
        ),
      ),
    );
  }

  Widget _console() {
    final p = EguiScope.of(context);
    return ColoredBox(
      color: p.panelBg,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        itemCount: _log.length,
        itemBuilder: (_, i) {
          final line = _log[i];
          final isWarn = line.startsWith('WARN');
          return Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(
              line,
              style: TextStyle(
                fontFamily: p.fontFamily,
                fontSize: p.fontSize,
                color: isWarn ? p.heading : p.subText,
                height: 1.3,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TreeRow extends StatefulWidget {
  const _TreeRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  State<_TreeRow> createState() => _TreeRowState();
}

class _TreeRowState extends State<_TreeRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = EguiScope.of(context);
    final bg = widget.selected
        ? p.sliderFill.withAlpha(0x55)
        : _hovered
        ? p.widgetHov
        : null;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: p.rowHeight,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          color: bg,
          alignment: Alignment.centerLeft,
          child: Text(widget.label, style: p.textSt),
        ),
      ),
    );
  }
}
