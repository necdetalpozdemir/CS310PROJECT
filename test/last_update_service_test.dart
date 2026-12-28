import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:myhabits/services/last_update_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final time = DateTime(2026, 12, 28, 15, 42);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the saved time is still there for a new service', () async {
    await LastUpdateService().save('user-1', time);
    expect(await LastUpdateService().load('user-1'), time);
  });

  test('another user does not see the time', () async {
    await LastUpdateService().save('user-1', time);
    expect(await LastUpdateService().load('user-2'), isNull);
  });

  test('missing, broken or wrong-typed values give null', () async {
    SharedPreferences.setMockInitialValues({
      'habits_updated_at_empty': '',
      'habits_updated_at_broken': 'not a date',
      'habits_updated_at_number': 42,
    });
    for (final uid in ['missing', 'empty', 'broken', 'number']) {
      expect(await LastUpdateService().load(uid), isNull, reason: uid);
    }
  });
}
