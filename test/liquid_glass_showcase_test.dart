import 'package:alir_ui_showcase/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AlirUiShowcaseApp renders all three showcase tabs cleanly', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const AlirUiShowcaseApp());
    await tester.pumpAndSettle();

    expect(find.text('alir UI Showcase'), findsOneWidget);
    expect(find.text('Spring-Physics Liquid Glass Dock'), findsOneWidget);

    // Switch to Desktop Theater tab
    await tester.tap(find.text('Theater'));
    await tester.pumpAndSettle();
    expect(find.text('Zero-Readback Player Chrome'), findsOneWidget);
    expect(find.text('Comments (Mock)'), findsOneWidget);

    // Toggle Episodes panel from bottom quick bar
    await tester.tap(find.text('Episodes'));
    await tester.pumpAndSettle();
    expect(find.text('Episodes (Mock)'), findsOneWidget);

    // Switch to Optical Studio tab
    await tester.tap(find.text('Optics'));
    await tester.pumpAndSettle();
    expect(find.text('iOS 27 Clear Preset'), findsOneWidget);
    expect(find.text('Frost (Blur)'), findsOneWidget);
  });
}
