import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The daily reminder setting shown on Profile.
class ReminderSetting {
  const ReminderSetting({required this.isOn, required this.time});

  final bool isOn;
  final TimeOfDay time;

  static const off = ReminderSetting(
    isOn: false,
    time: TimeOfDay(hour: 20, minute: 0),
  );
}

/// Saves small app settings on the phone with SharedPreferences,
/// so they are still there after the app is closed and opened again.
class SettingsService {
  static const _reminderOnKey = 'reminder_on';
  static const _reminderMinutesKey = 'reminder_minutes';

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
    // Stored as minutes after midnight, e.g. 20:30 -> 1230.
    await prefs.setInt(
      _reminderMinutesKey,
      setting.time.hour * 60 + setting.time.minute,
    );
  }
}
