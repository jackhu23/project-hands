import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/pop_sound.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('sound preference persists independently per patient', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final sound = DevicePopSound();
    await sound.setEnabled('P01', false);
    await sound.setEnabled('P02', true);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('balloon.sound.P01'), false);
    expect(prefs.getBool('balloon.sound.P02'), true);
    expect(prefs.getBool('balloon.sound.P03') ?? true, true);
    await sound.dispose();
  });
}
