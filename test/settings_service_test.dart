import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:myhabits/services/settings_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('reminder is off at 20:00 when nothing is saved', () async {
    final reminder = await SettingsService().loadReminder();
    expect(reminder.isOn, isFalse);
    expect(reminder.time, const TimeOfDay(hour: 20, minute: 0));
  });

  test('saved reminder is still there for a new service', () async {
    await SettingsService().saveReminder(
      const ReminderSetting(isOn: true, time: TimeOfDay(hour: 21, minute: 30)),
    );
    final reminder = await SettingsService().loadReminder();
    expect(reminder.isOn, isTrue);
    expect(reminder.time, const TimeOfDay(hour: 21, minute: 30));
  });

  test('last tab is saved and loaded again', () async {
    await SettingsService().saveLastTab(2);
    expect(await SettingsService().loadLastTab(), 2);
  });

  test('missing, wrong or wrong-typed values give the defaults', () async {
    SharedPreferences.setMockInitialValues({
      'reminder_on': 'yes',
      'reminder_minutes': 5000,
      'last_tab': 9,
    });
    final reminder = await SettingsService().loadReminder();
    expect(reminder.isOn, isFalse);
    expect(reminder.time, const TimeOfDay(hour: 20, minute: 0));
    expect(await SettingsService().loadLastTab(), 0);

    SharedPreferences.setMockInitialValues({'last_tab': 'profile'});
    expect(await SettingsService().loadLastTab(), 0);
  });
}
