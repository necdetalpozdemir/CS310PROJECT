# MyHabits

MyHabits is a mobile habit tracker built with Flutter. Users create daily habits such as "drink 2 L of water" or "study for 1 hour", check them off with one tap, and follow their streaks and weekly progress.

## Group 21

- Necdet Alp Özdemir – 33900
- Kerem Şahinoğlu – 35842
- Yusuf Arif Özkuttaş – 32097

## Requirements

- Flutter **3.47.9** (stable channel)
- iOS Simulator (Xcode 26.0 or newer), Android emulator or an Android phone
- Internet connection for signing up, logging in and the first load of your habits (see [Offline use](#offline-use))

## How to run

```bash
git clone https://github.com/necdetalpozdemir/CS310PROJECT.git
cd CS310PROJECT
flutter pub get
flutter run
```

### Data source setup

The app uses our Firebase project, and its settings are already in `lib/firebase_options.dart`, so no extra setup is needed: `flutter pub get` and `flutter run` are enough. Create an account on the Sign Up screen, or use the test account given in the Step 5 report (it is not in this repository on purpose).

To use your own Firebase project instead:

1. Create a project in the [Firebase console](https://console.firebase.google.com/) and turn on **Authentication → Email/Password** and **Cloud Firestore**.
2. Run `flutterfire configure` in the project folder. It rewrites `lib/firebase_options.dart` for your project.
3. Publish the rules in [`firestore.rules`](firestore.rules) (Firestore → Rules in the console).

## Release build (Android)

The ready APK is on the [Releases](https://github.com/necdetalpozdemir/CS310PROJECT/releases) page (v1.0). To build it yourself:

```bash
flutter build apk --release
```

The APK is created at `build/app/outputs/flutter-apk/app-release.apk`. It is signed with Flutter's debug key, which is enough for installing it on a phone but not for the Play Store. The app name is **MyHabits** and the version is 1.0.0.

## Firebase

- **Authentication:** email and password (sign up, log in, log out, password reset email, change password). The session is remembered, so a reopened app starts logged in.
- **Cloud Firestore:** every user has a document at `users/{uid}` with `uid`, `name`, `email` and `createdAt`. The user's habits are stored under it at `users/{uid}/habits/{habitId}` with `name`, `icon`, `color`, `days`, `dailyGoal`, `goalUnit`, `createdAt` and `completedDates` (days checked off, e.g. `"2026-12-16"`). Streaks are calculated from `completedDates`, so they are not stored separately.
- **Security rules:** [`firestore.rules`](firestore.rules) lets a signed-in user read and write only their own `users/{uid}` data.
- **State management:** Provider. `AuthProvider` holds the signed-in user and the loading / error state; `HabitProvider` follows the signed-in user's habits live, so a habit added, edited, checked off or deleted on one screen appears on every other screen. Screens never call Firebase directly but go through the classes in `lib/services/`.
- **SharedPreferences:** the daily reminder switch and time on Profile, the last opened tab (the app opens on it next time) and the time the habits were last updated are saved on the phone.

## Offline use

Firestore keeps a copy of the user's data on the phone, so the app keeps working without internet:

- **Habits you have already loaded** are shown from the phone. Today, My Habits and Progress then show an **"Offline. Last updated ..."** banner, which disappears when the connection is back and the list is refreshed from the server.
- **Adding, editing, deleting and checking off habits** work offline. The app doesn't wait for the server: it says the habit is saved on this device, and Firestore sends the changes when the phone is back online.
- **Sign up, log in, password reset and change password** need the server. Without internet they stop after about 10 seconds and show *"No internet connection. Please check your network."* instead of loading forever.
- **Logging out** first tries to send changes that are still waiting, then clears the habits stored on the phone, so the next user on the same phone never sees them.
- A user who logs in on a new phone needs internet once to load their habits; until then the screens say so.

## Tests

```bash
flutter test
```

The tests run without Firebase or internet: Firebase is replaced with small fake classes, and SharedPreferences with its in-memory test version. There are unit tests and widget tests in `test/`:

| File | What it checks |
| --- | --- |
| `habit_to_map_test.dart`, `habit_from_map_test.dart` | `Habit` is saved to and read from Firestore correctly, including missing or broken fields |
| `habit_provider_test.dart` | `HabitProvider`: writes go to the signed-in user, offline saves don't hang, the cached list is marked, log out clears the phone's data |
| `settings_service_test.dart` | Reminder and last tab are saved and loaded; wrong saved values fall back to defaults |
| `auth_offline_test.dart` | Sign up and log in stop with "No internet connection" instead of hanging |
| `last_update_service_test.dart` | The "last updated" time is saved per user |
| `habits_flow_test.dart` | Widget tests: adding, editing and deleting a habit (with Undo), form errors, long names, quick repeated taps on Save, sign up validation; also streaks, `AppUser` and Firebase error messages |
| `empty_habits_test.dart`, `offline_banner_test.dart` | Widget tests: empty lists and the offline banner on each screen |
| `widget_test.dart` | A logged-out user starts on the Welcome screen |

In VS Code the tests can also be run from the Testing panel (beaker icon).

## Known issues and limitations

- The daily reminder on Profile only saves the switch and the time; the app does not send notifications yet.
- Sign up and log in need an internet connection (see [Offline use](#offline-use)).
- The release APK is signed with the debug key, so it cannot be uploaded to the Play Store as it is.

## Project structure

```
lib/
  main.dart            app entry point (Firebase + providers + theme + routes)
  firebase_options.dart  Firebase project settings
  routes.dart          named routes
  utils/               shared colors, text styles, spacing, theme, validators
  models/              Habit and AppUser model classes (toMap / fromMap)
  services/            Firebase Auth, Firestore and SharedPreferences access
  providers/           ChangeNotifier classes used with Provider
  data/                fixed options for the habit form (icons, weekdays)
  widgets/             reusable widgets (HabitCard, StatTile, LoadStateView, ...)
  screens/
    auth/              AuthGate, Welcome, Log In, Sign Up, Forgot Password
    today/             Today (home) and Habit Detail
    habits/            My Habits, Add / Edit Habit
    progress/          Progress
    profile/           Profile & Settings, Change Password
assets/
  images/              local images (app logo, Welcome illustration)
  fonts/               Inter font (custom font, OFL licence)
```
