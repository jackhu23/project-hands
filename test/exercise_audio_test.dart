import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/pop_sound.dart';

import 'balloon_touch_exercise_test.dart'
    show bodyCenter, offBody, settle, touch;
import 'test_app.dart';

Future<FakePopSound> startAudioRun(
  WidgetTester tester, {
  bool muted = false,
}) async {
  await pumpApp(tester);
  final sound = FakePopSound()..enabled = !muted;
  popSoundFactory = () => sound;
  await tester.tap(find.text('Balloon Touch'));
  await settle(tester);
  await tester.tap(find.text('Start'));
  await settle(tester);
  return sound;
}

void main() {
  testWidgets('only a successful pop plays a note and completion chime', (
    tester,
  ) async {
    final sound = await startAudioRun(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await touch(tester, offBody(tester));
    expect(sound.pops, 0);
    expect(sound.arrivals, 0);
    await tester.tapAt(bodyCenter(tester));
    await tester.pump();
    expect(sound.pops, 1);
    expect(sound.arrivals, 0);
    await settle(tester);
    expect(sound.arrivals, 1);
  });

  testWidgets('mute after the final pop suppresses its pending arrival chime', (
    tester,
  ) async {
    final sound = await startAudioRun(tester);
    await tester.tapAt(bodyCenter(tester));
    await tester.pump();
    await tester.tap(find.byTooltip('Mute pop sound'));
    await settle(tester);
    expect(sound.enabled, isFalse);
    expect(sound.pops, 1);
    expect(sound.arrivals, 0);
  });

  testWidgets('a saved mute choice suppresses both sounds', (tester) async {
    final sound = await startAudioRun(tester, muted: true);
    expect(find.byTooltip('Enable pop sound'), findsOneWidget);
    await touch(tester, bodyCenter(tester));
    expect(sound.pops, 0);
    expect(sound.arrivals, 0);
  });
}
