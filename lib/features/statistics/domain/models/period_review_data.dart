import 'package:flutter/material.dart';
import 'package:contrail/shared/models/cycle_type.dart';

class PeriodReviewData {
  const PeriodReviewData({
    required this.habits,
    required this.bestHabits,
    required this.worstHabits,
  });

  final List<PeriodReviewHabitData> habits;
  final List<PeriodReviewHabitData> bestHabits;
  final List<PeriodReviewHabitData> worstHabits;

  double get averageProgress {
    if (habits.isEmpty) return 0;
    final total = habits.fold<double>(
      0,
      (sum, habit) => sum + habit.currentProgress,
    );
    return total / habits.length;
  }

  int get overachievedCount =>
      habits.where((habit) => habit.isOverachieved).length;
}

class PeriodReviewHabitData {
  const PeriodReviewHabitData({
    required this.habitId,
    required this.name,
    required this.color,
    required this.cycleType,
    required this.currentRange,
    required this.previousRange,
    required this.yearAgoRange,
    required this.currentProgress,
    required this.previousProgress,
    required this.yearAgoProgress,
    required this.isOverachieved,
  });

  final String habitId;
  final String name;
  final Color color;
  final CycleType cycleType;
  final DateTimeRange currentRange;
  final DateTimeRange previousRange;
  final DateTimeRange yearAgoRange;
  final double currentProgress;
  final double previousProgress;
  final double yearAgoProgress;
  final bool isOverachieved;

  double get periodOverPeriodDelta => currentProgress - previousProgress;

  double get yearOverYearDelta => currentProgress - yearAgoProgress;

  bool get comparisonsShareBaseline =>
      previousRange.start == yearAgoRange.start &&
      previousRange.end == yearAgoRange.end;
}
