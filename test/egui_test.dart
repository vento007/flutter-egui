import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:egui/egui.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: EguiScope(
    palette: EguiPalette.mocha,
    child: Center(child: child),
  ),
);

void main() {
  test('built-in palettes expose expected defaults', () {
    expect(EguiPalette.values, hasLength(4));
    expect(EguiPalette.mocha.name, 'Mocha');
    expect(EguiPalette.mocha.fontFamily, kEgFontFamily);
    expect(EguiPalette.mocha.fontSize, kEgFontSize);
  });

  testWidgets('button renders label and handles taps', (tester) async {
    var taps = 0;

    await tester.pumpWidget(
      EguiScope(
        palette: EguiPalette.mocha,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: EguiButton(label: 'Run', onPressed: () => taps++),
        ),
      ),
    );

    expect(find.text('Run'), findsOneWidget);
    await tester.tap(find.text('Run'));
    expect(taps, 1);
  });

  testWidgets('tab bar clamps selected index when tabs shrink', (tester) async {
    var tabs = const ['One', 'Two', 'Three'];
    var children = const [Text('First'), Text('Second'), Text('Third')];
    var initialIndex = 2;
    late StateSetter setHarnessState;

    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            setHarnessState = setState;
            return EguiTabBar(
              tabs: tabs,
              initialIndex: initialIndex,
              children: children,
            );
          },
        ),
      ),
    );

    expect(find.text('Third'), findsOneWidget);

    setHarnessState(() {
      tabs = const ['One'];
      children = const [Text('First')];
      initialIndex = 0;
    });
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('First'), findsOneWidget);
  });

  testWidgets('window returns to normal tree when dragging is disabled', (
    tester,
  ) async {
    var draggable = true;
    late StateSetter setHarnessState;
    const hostKey = ValueKey('window-host');

    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            setHarnessState = setState;
            return SizedBox(
              key: hostKey,
              child: EguiWindow(
                title: 'Window',
                draggable: draggable,
                child: const Text('Window Body'),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Window Body'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(hostKey),
        matching: find.text('Window Body'),
      ),
      findsNothing,
    );

    setHarnessState(() => draggable = false);
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(hostKey),
        matching: find.text('Window Body'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('window gives resizable content bounded dimensions', (
    tester,
  ) async {
    const childKey = ValueKey('resizable-window-child');
    const handleKey = ValueKey('egui-window-resize-handle');

    await tester.pumpWidget(
      _wrap(
        EguiWindow(
          title: 'Node Editor',
          resizable: true,
          initialWidth: 360,
          initialHeight: 240,
          minWidth: 240,
          minHeight: 160,
          maxWidth: 520,
          maxHeight: 360,
          contentPadding: EdgeInsets.zero,
          child: const SizedBox.expand(key: childKey),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final initialSize = tester.getSize(find.byKey(childKey));
    expect(initialSize.width, 360);
    expect(initialSize.height, greaterThan(0));

    await tester.drag(find.byKey(handleKey), const Offset(80, 40));
    await tester.pump();

    final resizedSize = tester.getSize(find.byKey(childKey));
    expect(resizedSize.width, 440);
    expect(resizedSize.height, greaterThan(initialSize.height));
  });

  testWidgets('column moves to overlay when dragging is enabled', (
    tester,
  ) async {
    var draggable = false;
    late StateSetter setHarnessState;
    const hostKey = ValueKey('column-host');

    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            setHarnessState = setState;
            return SizedBox(
              key: hostKey,
              child: EguiColumn(
                draggable: draggable,
                children: const [
                  EguiPane(title: 'Pane', child: Text('Column Body')),
                ],
              ),
            );
          },
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byKey(hostKey),
        matching: find.text('Column Body'),
      ),
      findsOneWidget,
    );

    setHarnessState(() => draggable = true);
    await tester.pump();
    await tester.pump();

    expect(find.text('Column Body'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(hostKey),
        matching: find.text('Column Body'),
      ),
      findsNothing,
    );
  });

  testWidgets('tooltip does not throw on narrow viewports', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(80, 120);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _wrap(
        EguiButton(
          label: 'Hover',
          tooltip: 'A very long tooltip that is wider than the viewport',
          onPressed: () {},
        ),
      ),
    );

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: tester.getCenter(find.text('Hover')));
    addTearDown(gesture.removePointer);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(
      find.text('A very long tooltip that is wider than the viewport'),
      findsOneWidget,
    );
  });

  testWidgets('color picker syncs external color while open', (tester) async {
    var color = const Color(0xFFFF0000);
    late StateSetter setHarnessState;

    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            setHarnessState = setState;
            return SizedBox(
              width: 180,
              child: EguiColorPicker(
                label: 'Color',
                color: color,
                onChanged: (value) => color = value,
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Color'));
    await tester.pump();
    expect(find.text('#FF0000'), findsOneWidget);

    setHarnessState(() => color = const Color(0xFF00FF00));
    await tester.pump();

    expect(find.text('#00FF00'), findsOneWidget);
  });

  testWidgets('dock layout renders collapsible side handles', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EguiScope(
          palette: EguiPalette.mocha,
          child: SizedBox(
            width: 640,
            height: 420,
            child: EguiDockLayout(
              left: const EguiLeftPanel(
                collapsible: true,
                child: Text('Left panel'),
              ),
              right: const EguiRightPanel(
                collapsible: true,
                child: Text('Right panel'),
              ),
              center: const Text('Center'),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Left panel'), findsOneWidget);
    expect(find.text('Right panel'), findsOneWidget);
    expect(find.text('Center'), findsOneWidget);
  });
}
