import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritmo_app/main.dart';

void main() {
  testWidgets('playback slider accepts a seek gesture', (tester) async {
    double? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlaybackSlider(
            position: const Duration(seconds: 20),
            total: 100000,
            onSeek: (value) => selected = value,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(Slider));
    await tester.pump();
    expect(selected, isNotNull);
    expect(selected!, inInclusiveRange(0, 100000));
  });
}
