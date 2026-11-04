import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/input/swipe_input.dart';

void main() {
  late List<SwipeDirection> commands;
  Future<void> mount(WidgetTester tester, {bool enabled = true}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SwipeInput(
            enabled: enabled,
            onSwipe: commands.add,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }

  setUp(() => commands = []);

  testWidgets('tap and small jitter do not trigger swipes', (tester) async {
    await mount(tester);
    await tester.tapAt(const Offset(200, 200));
    final gesture = await tester.startGesture(const Offset(200, 200));
    await gesture.moveBy(const Offset(12, 8));
    await gesture.up();
    expect(commands, isEmpty);
  });

  testWidgets('four dominant directions produce their respective commands', (
    tester,
  ) async {
    await mount(tester);
    for (final delta in [
      const Offset(-100, 0),
      const Offset(100, 0),
      const Offset(0, -100),
      const Offset(0, 100),
    ]) {
      final gesture = await tester.startGesture(const Offset(200, 200));
      await gesture.moveBy(delta);
      await gesture.up();
    }
    expect(commands, SwipeDirection.values);
  });

  testWidgets('one contact triggers only one command even after reversal', (
    tester,
  ) async {
    await mount(tester);
    final gesture = await tester.startGesture(const Offset(200, 200));
    await gesture.moveBy(const Offset(80, 0));
    await gesture.moveBy(const Offset(80, 0));
    await gesture.moveBy(const Offset(-240, 0));
    await gesture.up();
    expect(commands, [SwipeDirection.right]);
  });

  testWidgets('ambiguous diagonal and long hold are not swipes', (
    tester,
  ) async {
    await mount(tester);
    var gesture = await tester.startGesture(const Offset(200, 200));
    await gesture.moveBy(const Offset(100, 100));
    await gesture.up();
    gesture = await tester.startGesture(const Offset(200, 200));
    await gesture.moveBy(
      const Offset(100, 0),
      timeStamp: const Duration(seconds: 1),
    );
    await gesture.up();
    expect(commands, isEmpty);
  });

  testWidgets('second pointer is ignored and cancellation releases the first', (
    tester,
  ) async {
    await mount(tester);
    final first = await tester.startGesture(const Offset(200, 200), pointer: 1);
    final second = await tester.startGesture(
      const Offset(250, 250),
      pointer: 2,
    );
    await second.moveBy(const Offset(-100, 0));
    expect(commands, isEmpty);
    await first.cancel();
    await second.up();
    final next = await tester.startGesture(const Offset(200, 200), pointer: 3);
    await next.moveBy(const Offset(0, -100));
    await next.up();
    expect(commands, [SwipeDirection.up]);
  });

  testWidgets('pause invalidates an in-progress gesture', (tester) async {
    await mount(tester);
    final gesture = await tester.startGesture(const Offset(200, 200));
    await mount(tester, enabled: false);
    await gesture.moveBy(const Offset(100, 0));
    await mount(tester);
    await gesture.moveBy(const Offset(100, 0));
    await gesture.up();
    expect(commands, isEmpty);
  });
}
