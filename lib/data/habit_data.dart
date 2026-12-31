import 'package:flutter/material.dart';

/// Fixed choices for a habit, shared by the Add / Edit Habit form and the
/// Habit model.
class HabitData {
  HabitData._();

  /// Icons offered by the form. Firestore stores the position in this list,
  /// so add new icons at the end and never reorder it.
  static const List<IconData> icons = [
    Icons.water_drop_outlined,
    Icons.menu_book_outlined,
    Icons.directions_walk,
    Icons.self_improvement,
    Icons.fitness_center,
    Icons.bedtime_outlined,
  ];

  static const Set<int> everyDay = {1, 2, 3, 4, 5, 6, 7};
}
