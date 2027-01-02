import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/habit_provider.dart';
import 'routes.dart';
import 'utils/app_theme.dart';
import 'widgets/new_day_watcher.dart';

// Start Firebase before the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    // Providers above MaterialApp, so all screens can use them.
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        // HabitProvider follows the logged-in user.
        ChangeNotifierProxyProvider<AuthProvider, HabitProvider>(
          create: (_) => HabitProvider(),
          update: (_, auth, habits) => habits!..setUser(auth.uid),
        ),
      ],
      child: const MyHabitsApp(),
    ),
  );
}

class MyHabitsApp extends StatelessWidget {
  const MyHabitsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return NewDayWatcher(
      // At midnight, redraw the screens that show today's habits.
      onNewDay: () => context.read<HabitProvider>().refreshDay(),
      child: MaterialApp(
        title: 'MyHabits',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.welcome,
        routes: AppRoutes.routes,
      ),
    );
  }
}
