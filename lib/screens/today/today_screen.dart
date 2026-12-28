import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/habit_provider.dart';
import '../../models/habit.dart';
import '../../routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/date_labels.dart';
import '../../widgets/habit_card.dart';
import '../../widgets/load_state_view.dart';
import '../../widgets/offline_banner.dart';
import '../habits/habit_detail_screen.dart';

/// Home screen: a greeting, today's completion bar and only the habits
/// scheduled for today. Tapping the circle checks a habit off in one tap.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _undoBar;

  String get _greeting {
    final hour = DateTime.now().hour;
    final firstName = context.watch<AuthProvider>().user?.firstName ?? '';
    final period = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    // Without a name, show only the greeting instead of a trailing comma.
    return firstName.isEmpty ? period : '$period, $firstName';
  }

  /// One-tap check-in. No setState: HabitProvider saves it to Firestore,
  /// the habits stream sends the new list and this screen rebuilds.
  Future<void> _toggle(Habit habit) async {
    final saved = await context.read<HabitProvider>().toggleDone(
      habit,
      DateTime.now(),
    );
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your check-in. Try again.'),
        ),
      );
    }
  }

  void _addHabit() {
    // A new habit reaches this screen through HabitProvider, so there is
    // nothing to refresh when we come back.
    Navigator.pushNamed(context, AppRoutes.addHabit);
  }

  Future<void> _openDetail(Habit habit) async {
    // Habit Detail returns true if the habit was deleted there.
    // No setState: the habits stream already brings the new list.
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => HabitDetailScreen(habit: habit)),
    );
    if (mounted && deleted == true) _showUndo(habit);
  }

  /// Same Undo snackbar as on My Habits: UNDO puts the habit back in
  /// Firestore with the same id and check-ins.
  void _showUndo(Habit habit) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    // Read the provider now: the snackbar may outlive this context.
    final habits = context.read<HabitProvider>();
    final bar = messenger.showSnackBar(
      SnackBar(
        content: Text(
          '"${habit.name}" removed',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        // Lifts the snackbar above the floating "+" button.
        margin: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 80),
        duration: const Duration(seconds: 5),
        // Without this, a SnackBar with an action stays until it is tapped.
        persist: false,
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () async {
            final restored = await habits.restoreHabit(habit);
            if (!restored) {
              messenger.showSnackBar(
                SnackBar(
                  content: Text('Could not bring "${habit.name}" back.'),
                ),
              );
            }
          },
        ),
      ),
    );
    _undoBar = bar;
    // Forget the bar once it is gone, so dispose doesn't close it twice.
    bar.closed.then((_) {
      if (identical(_undoBar, bar)) _undoBar = null;
    });
  }

  @override
  void dispose() {
    // Like My Habits: Undo is only offered while the user stays here.
    _undoBar?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    // watch: this screen rebuilds every time HabitProvider changes.
    final habitState = context.watch<HabitProvider>();
    final habits = habitState.habits
        .where((habit) => habit.isScheduledOn(today))
        .toList();
    final doneCount = habits.where((habit) => habit.isDoneOn(today)).length;
    final ratio = habits.isEmpty ? 0.0 : doneCount / habits.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Today'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: Center(
              child: Text(
                DateLabels.weekdayDayMonth(today),
                style: AppTextStyles.caption,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add habit',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: _addHabit,
        child: const Icon(Icons.add),
      ),
      // Loading and error replace the page; the empty state is shown
      // inside it, under the greeting.
      body: OfflineBanner(
        // An error replaces the list, so there is nothing to mark then.
        visible: habitState.isFromCache && habitState.error == null,
        lastUpdated: habitState.lastUpdated,
        child: habitState.isLoading
            ? const LoadStateView.loading()
            : habitState.error != null
            ? Center(
                child: LoadStateView.error(
                  message: habitState.error!,
                  onRetry: habitState.retry,
                ),
              )
            // One ListView for the whole page, so it scrolls on small phones.
            : ListView(
                padding: AppSpacing.listPadding,
                children: [
                  Text(_greeting, style: AppTextStyles.title),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$doneCount of ${habits.length} done',
                          style: AppTextStyles.caption,
                        ),
                      ),
                      Text(
                        '${(ratio * 100).round()}%',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 8,
                      color: AppColors.primary,
                      backgroundColor: AppColors.border,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _QuoteBox(text: 'Small steps every day.'),
                  const SizedBox(height: AppSpacing.lg),
                  if (habitState.habits.isEmpty)
                    LoadStateView.empty(
                      icon: Icons.eco_outlined,
                      message:
                          'No habits yet.\nAdd your first habit to get started.',
                      actionLabel: 'Add a habit',
                      onAction: _addHabit,
                    )
                  else if (habits.isEmpty)
                    const LoadStateView.empty(
                      icon: Icons.event_available_outlined,
                      message:
                          'Nothing scheduled for today.\nEnjoy your free day!',
                    ),
                  for (final habit in habits) ...[
                    _buildHabitCard(habit, today),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildHabitCard(Habit habit, DateTime today) {
    final streak = habit.currentStreak;
    final done = habit.isDoneOn(today);

    return HabitCard(
      key: ValueKey(habit.id),
      habit: habit,
      subtitle: streak > 0 ? '$streak-day streak' : 'Start a streak today',
      subtitleIcon: streak > 0 ? Icons.local_fire_department : null,
      onTap: () => _openDetail(habit),
      trailing: IconButton(
        tooltip: done ? 'Mark as not done' : 'Mark as done',
        onPressed: () => _toggle(habit),
        icon: Icon(
          done ? Icons.check_circle : Icons.radio_button_unchecked,
          color: done ? AppColors.success : AppColors.textHint,
          size: 30,
        ),
      ),
    );
  }
}

/// The motivational line under the progress bar, with a blue bar on the left.
class _QuoteBox extends StatelessWidget {
  const _QuoteBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    // A one-sided Border can't have a borderRadius, so the corners are
    // rounded by clipping instead.
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.primaryLight.withValues(alpha: 0.5),
          border: const Border(
            left: BorderSide(color: AppColors.primary, width: 3),
          ),
        ),
        child: Text(
          '"$text"',
          style: AppTextStyles.body.copyWith(
            fontStyle: FontStyle.italic,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
