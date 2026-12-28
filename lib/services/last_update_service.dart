import 'package:shared_preferences/shared_preferences.dart';

/// Remembers on the phone when a user's habits last came from the server,
/// so the offline banner can show it even after the app is restarted.
class LastUpdateService {
  // One key per user, so accounts on the same phone never share a time.
  static String _key(String uid) => 'habits_updated_at_$uid';

  /// Returns null if nothing was saved yet or the saved value is unreadable.
  Future<DateTime?> load(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return DateTime.tryParse(prefs.getString(_key(uid)) ?? '');
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String uid, DateTime time) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(uid), time.toIso8601String());
    } catch (_) {
      // Only the time in the banner is lost, the habits are not affected.
    }
  }
}
