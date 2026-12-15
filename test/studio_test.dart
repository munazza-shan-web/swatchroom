import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swatch/main.dart';

void main() {
  testWidgets('compact phone generates and saves', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const Studio(memory: true));
    await t.pumpAndSettle();
    for (final f in [
      find.text('Generate'),
      find.byTooltip('Save palette'),
      find.text('Save'),
      find.text('Saved'),
    ]) {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }
    expect(find.text('Palette 1'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
