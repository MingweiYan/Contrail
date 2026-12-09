import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:contrail/features/statistics/domain/models/period_review_data.dart';
import 'package:contrail/shared/models/cycle_type.dart';
import 'package:contrail/shared/models/goal_type.dart';
import 'package:contrail/shared/models/habit.dart';
import 'package:contrail/shared/utils/habit_record_statistics.dart';
import 'package:contrail/shared/utils/time_management_util.dart';

class PeriodReviewService {
  PeriodReviewService({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  PeriodReviewData build(
    List<Habit> habits, {
    WeekStartDay weekStartDay = WeekStartDay.monday,
  }) {
    final today = TimeManagementUtil.dateOnly(_now());
    final items = habits
        .where(_hasReviewableGoal)
        .map(
          (habit) =>
              _buildHabitData(habit, today: today, weekStartDay: weekStartDay),
        )
        .toList();

    final best = [...items]..sort(_compareBestFirst);
    final worst = [...items]..sort(_compareWorstFirst);

    return PeriodReviewData(
      habits: List.unmodifiable(items),
      bestHabits: List.unmodifiable(best.take(3)),
      worstHabits: List.unmodifiable(worst.take(3)),
    );
  }

  bool _hasReviewableGoal(Habit habit) {
    return habit.cycleType != null &&
        habit.targetDays != null &&
        habit.targetDays! > 0;
  }

  PeriodReviewHabitData _buildHabitData(
    Habit habit, {
    required DateTime today,
    required WeekStartDay weekStartDay,
  }) {
    final cycleType = habit.cycleType!;
    final currentNaturalRange = _naturalRange(
      cycleType,
      today,
      weekStartDay: weekStartDay,
    );
    final currentRange = DateTimeRange(
      start: currentNaturalRange.start,
      end: today,
    );
    final elapsedDays = TimeManagementUtil.inclusiveCalendarDayCount(
      currentRange.start,
      currentRange.end,
    );
    final previousNaturalRange = _naturalRange(
      cycleType,
      _previousPeriodAnchor(cycleType, currentNaturalRange.start),
      weekStartDay: weekStartDay,
    );
    final yearAgoNaturalRange = _naturalRange(
      cycleType,
      _sameCalendarDateLastYear(today),
      weekStartDay: weekStartDay,
    );
    final previousRange = _comparableRange(previousNaturalRange, elapsedDays);
    final yearAgoRange = _comparableRange(yearAgoNaturalRange, elapsedDays);
    final current = _progressFor(habit, currentRange);
    final previous = _progressFor(habit, previousRange);
    final yearAgo = _progressFor(habit, yearAgoRange);

    return PeriodReviewHabitData(
      habitId: habit.id,
      name: habit.name,
      color: habit.color,
      cycleType: cycleType,
      currentRange: currentRange,
      previousRange: previousRange,
      yearAgoRange: yearAgoRange,
      currentProgress: current.score.clamp(0.0, 1.0),
      previousProgress: previous.score.clamp(0.0, 1.0),
      yearAgoProgress: yearAgo.score.clamp(0.0, 1.0),
      isOverachieved:
          habit.goalType == GoalType.positive && current.rawProgress > 1,
    );
  }

  DateTimeRange _naturalRange(
    CycleType cycleType,
    DateTime anchor, {
    required WeekStartDay weekStartDay,
  }) {
    final day = TimeManagementUtil.dateOnly(anchor);
    switch (cycleType) {
      case CycleType.daily:
        return DateTimeRange(start: day, end: day);
      case CycleType.weekly:
        final start = TimeManagementUtil.getWeekStartDate(
          day,
          weekStartDay: weekStartDay,
        );
        return DateTimeRange(
          start: start,
          end: TimeManagementUtil.addCalendarDays(start, 6),
        );
      case CycleType.monthly:
        return DateTimeRange(
          start: DateTime(day.year, day.month, 1),
          end: DateTime(day.year, day.month + 1, 0),
        );
      case CycleType.annual:
        return DateTimeRange(
          start: DateTime(day.year, 1, 1),
          end: DateTime(day.year, 12, 31),
        );
    }
  }

  DateTime _previousPeriodAnchor(CycleType cycleType, DateTime currentStart) {
    switch (cycleType) {
      case CycleType.daily:
        return TimeManagementUtil.addCalendarDays(currentStart, -1);
      case CycleType.weekly:
        return TimeManagementUtil.addCalendarDays(currentStart, -7);
      case CycleType.monthly:
        return DateTime(currentStart.year, currentStart.month - 1, 1);
      case CycleType.annual:
        return DateTime(currentStart.year - 1, 1, 1);
    }
  }

  DateTime _sameCalendarDateLastYear(DateTime date) {
    final candidate = DateTime(date.year - 1, date.month, date.day);
    if (candidate.month == date.month) return candidate;
    return DateTime(date.year - 1, date.month + 1, 0);
  }

  DateTimeRange _comparableRange(DateTimeRange naturalRange, int elapsedDays) {
    final comparableEnd = TimeManagementUtil.addCalendarDays(
      naturalRange.start,
      math.max(0, elapsedDays - 1),
    );
    return DateTimeRange(
      start: naturalRange.start,
      end: comparableEnd.isAfter(naturalRange.end)
          ? naturalRange.end
          : comparableEnd,
    );
  }

  _HabitProgress _progressFor(Habit habit, DateTimeRange range) {
    final completedDays = HabitRecordStatistics.recordedDayCountInRange(
      habit,
      range,
    );
    final countProgress = completedDays / habit.targetDays!;
    var rawProgress = countProgress;

    final targetTimeMinutes = habit.targetTimeMinutes;
    if (habit.trackTime && targetTimeMinutes != null && targetTimeMinutes > 0) {
      final completedMinutes =
          HabitRecordStatistics.durationInRange(habit, range).inSeconds / 60;
      final timeProgress = completedMinutes / targetTimeMinutes;
      rawProgress = math.max(countProgress, timeProgress);
    }

    if (habit.goalType == GoalType.negative) {
      return _HabitProgress(rawProgress: rawProgress, score: 1 - rawProgress);
    }
    return _HabitProgress(rawProgress: rawProgress, score: rawProgress);
  }

  int _compareBestFirst(
    PeriodReviewHabitData first,
    PeriodReviewHabitData second,
  ) {
    final progressComparison = second.currentProgress.compareTo(
      first.currentProgress,
    );
    if (progressComparison != 0) return progressComparison;
    final periodComparison = second.periodOverPeriodDelta.compareTo(
      first.periodOverPeriodDelta,
    );
    if (periodComparison != 0) return periodComparison;
    final yearComparison = second.yearOverYearDelta.compareTo(
      first.yearOverYearDelta,
    );
    if (yearComparison != 0) return yearComparison;
    return first.habitId.compareTo(second.habitId);
  }

  int _compareWorstFirst(
    PeriodReviewHabitData first,
    PeriodReviewHabitData second,
  ) {
    final progressComparison = first.currentProgress.compareTo(
      second.currentProgress,
    );
    if (progressComparison != 0) return progressComparison;
    final periodComparison = first.periodOverPeriodDelta.compareTo(
      second.periodOverPeriodDelta,
    );
    if (periodComparison != 0) return periodComparison;
    final yearComparison = first.yearOverYearDelta.compareTo(
      second.yearOverYearDelta,
    );
    if (yearComparison != 0) return yearComparison;
    return first.habitId.compareTo(second.habitId);
  }
}

class _HabitProgress {
  const _HabitProgress({required this.rawProgress, required this.score});

  final double rawProgress;
  final double score;
}
