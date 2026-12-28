import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import '../../routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/habit_card.dart';
import '../../widgets/load_state_view.dart';
import '../../widgets/offline_banner.dart';
import 'add_edit_habit_screen.dart';
import 'habit_detail_screen.dart';

enum _HabitFilter { all, daily, weekly }

/// Every habit of the user as a list of cards, with filters,
/// edit (pen), delete (trash) and Undo.
///
/// The list comes from Firestore through [HabitProvider], so a habit added
/// or changed on any screen shows up here without a manual refresh.
class MyHabitsScreen extends StatefulWidget {
  const MyHabitsScreen({super.key});

  @override
  State<MyHabitsScreen> createState() => _MyHabitsScreenState();
}

class _MyHabitsScreenState extends State<MyHabitsScreen> {
  _HabitFilter _filter = _HabitFilter.all;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _undoBar;

  @override
  void dispose() {
    // Undo is only offered while the user stays on this screen.
    _undoBar?.close();
    super.dispose();
  }

  List<Habit> _filtered(List<Habit> habits) => switch (_filter) {
    _HabitFilter.all => habits,
    _HabitFilter.daily => habits.where((habit) => habit.isEveryDay).toList(),
    _HabitFilter.weekly =>
      habits.where((habit) => !habit.isEveryDay).toList(),
  };

  // No setState after these: the list updates itself from HabitProvider.
  void _addHabit() => Navigator.pushNamed(context, AppRoutes.addHabit);

  void _editHabit(Habit habit) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddEditHabitScreen(habit: habit)),
    );
  }

  Future<void> _openDetail(Habit habit) async {
    // Habit Detail returns a value only when the habit was deleted there.
    final deleted = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(builder: (_) => HabitDetailScreen(habit: habit)),
    );
    if (mounted && deleted != null) _showUndo(habit);
  }

  // Lifts the snackbar above the floating "+" button.
  EdgeInsets get _snackBarMargin =>
      const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 80);

  void _showMessage(ScaffoldMessengerState messenger, String message) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), margin: _snackBarMargin));
  }

  Future<void> _deleteHabit(Habit habit) async {
    final streak = habit.currentStreak;
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete "${habit.name}"?',
      message: streak > 0
          ? "This habit and its $streak-day streak will be removed. "
                "This can't be undone after you leave the screen."
          : "This habit will be removed. "
                "This can't be undone after you leave the screen.",
      confirmLabel: 'Delete',
      icon: Icons.delete_outline,
    );
    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final deleted = await context.read<HabitProvider>().deleteHabit(habit);
    if (!mounted) return;
    if (!deleted) {
      _showMessage(messenger, 'Could not delete "${habit.name}". Try again.');
      return;
    }
    // The card disappears by itself when Firestore sends the new list.
    _showUndo(habit);
  }

  /// Shows '"Gym" removed' with an UNDO button that puts the habit back
  /// in Firestore, with the same id and check-ins.
  void _showUndo(Habit habit) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final habits = context.read<HabitProvider>();
    final bar = messenger.showSnackBar(
      SnackBar(
        content: Text(
          '"${habit.name}" removed',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        margin: _snackBarMargin,
        duration: const Duration(seconds: 5),
        persist: false,
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () async {
            final restored = await habits.restoreHabit(habit);
            if (!restored) {
              _showMessage(messenger, 'Could not bring "${habit.name}" back.');
            }
          },
        ),
      ),
    );
    _undoBar = bar;
    bar.closed.then((_) {
      if (identical(_undoBar, bar)) _undoBar = null;
    });
  }

  String _filterLabel(_HabitFilter filter, int total) => switch (filter) {
    _HabitFilter.all => 'All ($total)',
    _HabitFilter.daily => 'Daily',
    _HabitFilter.weekly => 'Weekly',
  };

  @override
  Widget build(BuildContext context) {
    final habitState = context.watch<HabitProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('My Habits')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add habit',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: _addHabit,
        child: const Icon(Icons.add),
      ),
      body: OfflineBanner(
        // An error replaces the list, so there is nothing to mark then.
        visible: habitState.isFromCache && habitState.error == null,
        lastUpdated: habitState.lastUpdated,
        child: _buildBody(habitState),
      ),
    );
  }

  /// Loading, error and "no habits yet" first; otherwise filters and list.
  Widget _buildBody(HabitProvider habitState) {
    if (habitState.isLoading) return const LoadStateView.loading();

    final error = habitState.error;
    if (error != null) {
      return Center(
        child: LoadStateView.error(message: error, onRetry: habitState.retry),
      );
    }

    final allHabits = habitState.habits;
    if (allHabits.isEmpty) {
      return Center(
        child: LoadStateView.empty(
          icon: Icons.checklist,
          message: 'No habits yet. Tap + to add your first one.',
          actionLabel: 'Add habit',
          onAction: _addHabit,
        ),
      );
    }

    final habits = _filtered(allHabits);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final filter in _HabitFilter.values)
                  ChoiceChip(
                    label: Text(_filterLabel(filter, allHabits.length)),
                    selected: _filter == filter,
                    showCheckmark: false,
                    selectedColor: AppColors.primaryLight,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: habits.isEmpty
              ? const _EmptyState()
              : ListView.separated(
                  padding: AppSpacing.listPadding,
                  itemCount: habits.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final habit = habits[index];
                    return HabitCard(
                      key: ValueKey(habit.id),
                      habit: habit,
                      subtitle:
                          '${habit.frequencyLabel} · best ${habit.bestStreak}',
                      onTap: () => _openDetail(habit),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit ${habit.name}',
                            color: AppColors.primary,
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _editHabit(habit),
                          ),
                          IconButton(
                            tooltip: 'Delete ${habit.name}',
                            color: AppColors.danger,
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _deleteHabit(habit),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Shown when there are habits, but none match the selected filter.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.screenPadding,
        child: Text(
          'No habits match this filter.',
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
