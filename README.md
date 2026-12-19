# MyHabits

MyHabits is a mobile habit tracker built with Flutter. Users create daily habits such as "drink 2 L of water" or "study for 1 hour", check them off with one tap, and follow their streaks and weekly progress.

## Group 21

- Necdet Alp Özdemir – 33900
- Kerem Şahinoğlu – 35842
- Yusuf Arif Özkuttaş – 32097

## Requirements

- Flutter **3.47.9** (stable channel)
- iOS Simulator (Xcode 26.0 or newer) or Android emulator
- Internet connection (the app uses Firebase)

## How to run

```bash
git clone https://github.com/necdetalpozdemir/CS310PROJECT.git
cd CS310PROJECT
flutter pub get
flutter run
```

The Firebase settings are already in `lib/firebase_options.dart`, so no extra setup is needed. Create an account on the Sign Up screen, or use the test account given in the Step 3 report.

## Firebase

- **Authentication:** email and password (sign up, log in, log out, password reset email, change password). The session is remembered, so a reopened app starts logged in.
- **Cloud Firestore:** every user has a document at `users/{uid}` with `uid`, `name`, `email` and `createdAt`. The user's habits are stored under it at `users/{uid}/habits/{habitId}` with `name`, `icon`, `color`, `days`, `dailyGoal`, `goalUnit`, `createdAt` and `completedDates` (days checked off, e.g. `"2026-12-16"`). Streaks are calculated from `completedDates`, so they are not stored separately.
- **Security rules:** [`firestore.rules`](firestore.rules) lets a signed-in user read and write only their own `users/{uid}` data.
- **State management:** Provider. `AuthProvider` holds the signed-in user and the loading / error state; `HabitProvider` follows the signed-in user's habits live, so a habit added, edited, checked off or deleted on one screen appears on every other screen. Screens never call Firebase directly but go through the classes in `lib/services/`.
- **SharedPreferences:** the daily reminder switch and time on Profile are saved on the phone.

## Tests

```bash
flutter test
```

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
