import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Daily reminder setting on Profile.
class ReminderSetting {
  const ReminderSetting({required this.isOn, required this.time});

  final bool isOn;
  final TimeOfDay time;

  static const off = ReminderSetting(
    isOn: false,
    time: TimeOfDay(hour: 20, minute: 0),
  );
}

// Saves settings on the phone (SharedPreferences).
class SettingsService {
  static const _reminderOnKey = 'reminder_on';
  static const _reminderMinutesKey = 'reminder_minutes';
  static const _lastTabKey = 'last_tab';

  // Number of tabs in the bottom bar.
  static const tabCount = 4;

  Future<ReminderSetting> loadReminder() async {
    final prefs = await SharedPreferences.getInstance();
    final minutes = prefs.getInt(_reminderMinutesKey);
    return ReminderSetting(
      isOn: prefs.getBool(_reminderOnKey) ?? false,
      time: minutes == null
          ? ReminderSetting.off.time
          : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
  }

  Future<void> saveReminder(ReminderSetting setting) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reminderOnKey, setting.isOn);
    // Saved as minutes, e.g. 20:30 -> 1230.
    await prefs.setInt(
      _reminderMinutesKey,
      setting.time.hour * 60 + setting.time.minute,
    );
  }

  // Last opened tab. A missing or wrong value falls back to Today (0).
  Future<int> loadLastTab() async {
    final prefs = await SharedPreferences.getInstance();
    final index = prefs.getInt(_lastTabKey) ?? 0;
    return index >= 0 && index < tabCount ? index : 0;
  }

  Future<void> saveLastTab(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastTabKey, index);
  }
}
