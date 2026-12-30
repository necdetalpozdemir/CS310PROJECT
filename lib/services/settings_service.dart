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
    // prefs.get instead of getInt/getBool: a wrong type gives the default
    // instead of throwing.
    final isOn = prefs.get(_reminderOnKey);
    final minutes = prefs.get(_reminderMinutesKey);
    var time = ReminderSetting.off.time;
    if (minutes is int && minutes >= 0 && minutes < 24 * 60) {
      time = TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
    }
    return ReminderSetting(isOn: isOn is bool ? isOn : false, time: time);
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
    final index = prefs.get(_lastTabKey);
    return index is int && index >= 0 && index < tabCount ? index : 0;
  }

  Future<void> saveLastTab(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastTabKey, index);
  }
}
