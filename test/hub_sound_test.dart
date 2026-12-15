import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/pop_sound.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app.dart';

class PreferenceBackedSound extends FakePopSound {
  @override
  Future<bool> prepare(String patientId) async {
    enabled = await readSoundPreference(patientId);
    return enabled;
  }

  @override
  Future<void> setEnabled(String patientId, bool value) async {
    enabled = value;
    await writeSoundPreference(patientId, value);
  }
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('sound choice carries into exercise and refreshes on return', (
    tester,
  ) async {
    await pumpApp(tester);
    popSoundFactory = PreferenceBackedSound.new;
    await tester.tap(find.text('Balloon Touch'));
    await settle(tester);

    expect(find.text('Sound on'), findsOneWidget);
    await tester.tap(find.text('Sound on'));
    await settle(tester);
    expect(find.text('Sound off'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('balloon.sound.P-001'), false);

    await tester.tap(find.text('Start'));
    await settle(tester);
    expect(find.byTooltip('Enable pop sound'), findsOneWidget);
    await tester.tap(find.byTooltip('Enable pop sound'));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Sound on'), findsOneWidget);
    expect(preferences.getBool('balloon.sound.P-001'), true);
  });

  testWidgets('plan shortcut uses the same sound choice', (tester) async {
    await pumpApp(tester, null, const Size(1280, 800), true);
    popSoundFactory = PreferenceBackedSound.new;
    await tester.tap(find.text('Balloon Touch'));
    await settle(tester);
    await tester.tap(find.text('Sound on'));
    await settle(tester);
    final starts = find.text('Start');
    await tester.tap(starts.first);
    await settle(tester);
    expect(find.byTooltip('Enable pop sound'), findsOneWidget);
  });
}
