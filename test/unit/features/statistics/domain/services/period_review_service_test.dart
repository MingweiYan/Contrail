import 'package:contrail/features/statistics/domain/services/period_review_service.dart';
import 'package:contrail/shared/models/cycle_type.dart';
import 'package:contrail/shared/models/goal_type.dart';
import 'package:contrail/shared/models/habit.dart';
import 'package:contrail/shared/utils/time_management_util.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 5, 12);
  late PeriodReviewService service;

  setUp(() {
    service = PeriodReviewService(now: () => now);
  });

  test('each habit uses its own natural cycle and comparable ranges', () {
    final habits = [
      _habit(id: 'daily', cycleType: CycleType.daily, targetDays: 1),
      _habit(id: 'weekly', cycleType: CycleType.weekly, targetDays: 4),
      _habit(id: 'monthly', cycleType: CycleType.monthly, targetDays: 10),
      _habit(id: 'annual', cycleType: CycleType.annual, targetDays: 100),
    ];

    final data = service.build(habits);
    final byId = {for (final item in data.habits) item.habitId: item};

    expect(byId['daily']!.currentRange.start, DateTime(2026, 11, 5));
    expect(byId['daily']!.currentRange.end, DateTime(2026, 11, 5));
    expect(byId['daily']!.previousRange.start, DateTime(2026, 11, 4));
    expect(byId['daily']!.yearAgoRange.start, DateTime(2025, 11, 5));

    expect(byId['weekly']!.currentRange.start, DateTime(2026, 11, 2));
    expect(byId['weekly']!.currentRange.end, DateTime(2026, 11, 5));
    expect(byId['weekly']!.previousRange.start, DateTime(2026, 10, 26));
    expect(byId['weekly']!.previousRange.end, DateTime(2026, 10, 29));
    expect(byId['weekly']!.yearAgoRange.start, DateTime(2025, 11, 3));
    expect(byId['weekly']!.yearAgoRange.end, DateTime(2025, 11, 6));

    expect(byId['monthly']!.currentRange.start, DateTime(2026, 11, 1));
    expect(byId['monthly']!.currentRange.end, DateTime(2026, 11, 5));
    expect(byId['monthly']!.previousRange.start, DateTime(2026, 10, 1));
    expect(byId['monthly']!.previousRange.end, DateTime(2026, 10, 5));
    expect(byId['monthly']!.yearAgoRange.start, DateTime(2025, 11, 1));
    expect(byId['monthly']!.yearAgoRange.end, DateTime(2025, 11, 5));

    expect(byId['annual']!.currentRange.start, DateTime(2026, 1, 1));
    expect(byId['annual']!.currentRange.end, DateTime(2026, 11, 5));
    expect(byId['annual']!.previousRange.start, DateTime(2025, 1, 1));
    expect(byId['annual']!.previousRange.end, DateTime(2025, 11, 5));
    expect(byId['annual']!.comparisonsShareBaseline, isTrue);
  });

  test('weekly ranges follow the personalized first day of week', () {
    final data = service.build([
      _habit(id: 'weekly', cycleType: CycleType.weekly, targetDays: 4),
    ], weekStartDay: WeekStartDay.sunday);

    final item = data.habits.single;
    expect(item.currentRange.start, DateTime(2026, 11, 1));
    expect(item.currentRange.end, DateTime(2026, 11, 5));
    expect(item.previousRange.start, DateTime(2026, 10, 25));
    expect(item.previousRange.end, DateTime(2026, 10, 29));
  });

  test('normalizes current progress and computes period and year deltas', () {
    final habit = _habit(
      id: 'read',
      cycleType: CycleType.weekly,
      targetDays: 4,
      completedDates: [
        DateTime(2026, 11, 2),
        DateTime(2026, 11, 4),
        DateTime(2026, 10, 26),
        DateTime(2026, 10, 27),
        DateTime(2026, 10, 29),
        DateTime(2025, 11, 4),
      ],
    );

    final item = service.build([habit]).habits.single;

    expect(item.currentProgress, 0.5);
    expect(item.previousProgress, 0.75);
    expect(item.yearAgoProgress, 0.25);
    expect(item.periodOverPeriodDelta, -0.25);
    expect(item.yearOverYearDelta, 0.25);
  });

  test(
    'uses the stronger count or time progress and marks overachievement',
    () {
      final habit = Habit(
        id: 'focus',
        name: '专注',
        cycleType: CycleType.weekly,
        targetDays: 7,
        trackTime: true,
        targetTimeMinutes: 60,
        trackingDurations: {
          DateTime(2026, 11, 3, 9): const [Duration(minutes: 90)],
          DateTime(2026, 10, 27, 9): const [Duration(minutes: 30)],
        },
      );

      final item = service.build([habit]).habits.single;

      expect(item.currentProgress, 1);
      expect(item.isOverachieved, isTrue);
      expect(item.previousProgress, 0.5);
    },
  );

  test('negative goals score their remaining allowance', () {
    final habit = _habit(
      id: 'snack',
      cycleType: CycleType.weekly,
      targetDays: 2,
      goalType: GoalType.negative,
      completedDates: [
        DateTime(2026, 11, 3),
        DateTime(2025, 11, 3),
        DateTime(2025, 11, 4),
      ],
    );

    final item = service.build([habit]).habits.single;

    expect(item.currentProgress, 0.5);
    expect(item.previousProgress, 1);
    expect(item.yearAgoProgress, 0);
    expect(item.periodOverPeriodDelta, -0.5);
    expect(item.yearOverYearDelta, 0.5);
    expect(item.isOverachieved, isFalse);
  });

  test('only reviewable targets are included and top lists are stable', () {
    final habits = [
      _habit(
        id: 'perfect',
        cycleType: CycleType.monthly,
        targetDays: 1,
        completedDates: [DateTime(2026, 11, 2)],
      ),
      _habit(
        id: 'good',
        cycleType: CycleType.monthly,
        targetDays: 4,
        completedDates: [
          DateTime(2026, 11, 1),
          DateTime(2026, 11, 2),
          DateTime(2026, 11, 3),
        ],
      ),
      _habit(
        id: 'middle',
        cycleType: CycleType.monthly,
        targetDays: 4,
        completedDates: [DateTime(2026, 11, 1), DateTime(2026, 11, 2)],
      ),
      _habit(
        id: 'low',
        cycleType: CycleType.monthly,
        targetDays: 4,
        completedDates: [DateTime(2026, 11, 1)],
      ),
      _habit(id: 'empty', cycleType: CycleType.monthly, targetDays: 4),
      Habit(id: 'no-target', name: '无目标', cycleType: CycleType.daily),
      Habit(id: 'no-cycle', name: '无周期', targetDays: 1),
    ];

    final data = service.build(habits);

    expect(data.habits, hasLength(5));
    expect(data.bestHabits.map((item) => item.habitId), [
      'perfect',
      'good',
      'middle',
    ]);
    expect(data.worstHabits.map((item) => item.habitId), [
      'empty',
      'low',
      'middle',
    ]);
    expect(data.averageProgress, closeTo(0.5, 0.001));
  });
}

Habit _habit({
  required String id,
  required CycleType cycleType,
  required int targetDays,
  GoalType goalType = GoalType.positive,
  List<DateTime> completedDates = const [],
}) {
  return Habit(
    id: id,
    name: id,
    cycleType: cycleType,
    targetDays: targetDays,
    goalType: goalType,
    dailyCompletionStatus: {for (final date in completedDates) date: true},
  );
}
