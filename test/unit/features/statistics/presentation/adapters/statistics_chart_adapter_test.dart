import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:contrail/features/statistics/presentation/adapters/statistics_chart_adapter.dart';
import 'package:contrail/shared/models/habit.dart';
import 'package:contrail/shared/models/cycle_type.dart';
import 'package:contrail/shared/models/goal_type.dart';
import 'package:contrail/shared/utils/time_management_util.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('StatisticsChartAdapter', () {
    late StatisticsChartAdapter adapter;

    setUp(() {
      adapter = StatisticsChartAdapter();
    });

    test('generateTitlesData 应该生成周视图的标题', () {
      final titles = adapter.generateTitlesData(
        'week',
        selectedYear: 2024,
        selectedWeek: 1,
      );

      expect(titles.length, 7);
    });

    test('generateTitlesData 应该生成月视图的标题', () {
      final titles = adapter.generateTitlesData(
        'month',
        selectedYear: 2024,
        selectedMonth: 1,
      );

      expect(titles.isNotEmpty, true);
    });

    test('generateTitlesData 应该生成年视图的标题', () {
      final titles = adapter.generateTitlesData('year');

      expect(titles.length, 12);
      expect(titles[0], '1月');
      expect(titles[11], '12月');
    });

    test('getTooltipLabel 应该返回正确的提示标签', () {
      final weekLabel = adapter.getTooltipLabel(
        'count',
        0,
        1.0,
        'week',
        selectedYear: 2024,
        selectedWeek: 1,
      );

      expect(weekLabel.isNotEmpty, true);

      final monthLabel = adapter.getTooltipLabel('count', 0, 1.0, 'month');

      expect(monthLabel.isNotEmpty, true);

      final yearLabel = adapter.getTooltipLabel('count', 0, 1.0, 'year');

      expect(yearLabel.isNotEmpty, true);
    });

    test('generateTrendSpots 应该生成趋势点数据', () {
      final habit = Habit(
        id: 'test',
        name: '测试习惯',
        colorValue: Colors.blue.toARGB32(),
        icon: 'run',
      );

      final spots = adapter.generateTrendSpots(
        habit,
        'count',
        'week',
        2024,
        1,
        1,
        WeekStartDay.monday,
      );

      expect(spots.length, 7);
    });

    test('generateTrendSpots 对于不追踪时间的习惯，时间图应该返回0', () {
      final habit = Habit(
        id: 'test',
        name: '测试习惯',
        colorValue: Colors.blue.toARGB32(),
        icon: 'run',
        trackTime: false,
      );

      final spots = adapter.generateTrendSpots(
        habit,
        'time',
        'week',
        2024,
        1,
        1,
        WeekStartDay.monday,
      );

      expect(spots.length, 7);
      for (var spot in spots) {
        expect(spot.y, 0.0);
      }
    });

    test('generateCountTrendDataWithOffset 应该生成带偏移量的数据', () {
      final habit = Habit(
        id: 'test',
        name: '测试习惯',
        colorValue: Colors.blue.toARGB32(),
        icon: 'run',
      );

      final spots = adapter.generateCountTrendDataWithOffset(habit, 'week', 0);

      expect(spots.length, 7);
    });

    test('generateTimeTrendDataWithOffset 对于不追踪时间的习惯应该返回0', () {
      final habit = Habit(
        id: 'test',
        name: '测试习惯',
        colorValue: Colors.blue.toARGB32(),
        icon: 'run',
        trackTime: false,
      );

      final spots = adapter.generateTimeTrendDataWithOffset(habit, 'week', 0);

      expect(spots.length, 7);
      for (var spot in spots) {
        expect(spot.y, 0.0);
      }
    });

    testWidgets('generatePieData 应该生成饼图数据', (tester) async {
      await _initializeScreenUtil(tester);

      final completedDays = 5;
      final remainingDays = 3;
      final habitColor = Colors.blue;
      final remainingColor = Colors.grey.shade400;

      final result = adapter.generatePieData(
        completedDays,
        remainingDays,
        habitColor,
        remainingColor: remainingColor,
        completedForeground: Colors.white,
        remainingForeground: Colors.black54,
      );

      expect(result.length, 2);
      expect(result[0].value, completedDays.toDouble());
      expect(result[0].color, habitColor);
      expect(result[0].title, '$completedDays');
      expect(result[1].value, remainingDays.toDouble());
      expect(result[1].color, remainingColor);
      expect(result[1].title, '$remainingDays');
    });

    testWidgets('generatePieData 当没有剩余天数时只显示完成部分', (tester) async {
      await _initializeScreenUtil(tester);

      final completedDays = 10;
      final remainingDays = 0;
      final habitColor = Colors.green;

      final result = adapter.generatePieData(
        completedDays,
        remainingDays,
        habitColor,
        remainingColor: Colors.grey,
        completedForeground: Colors.white,
        remainingForeground: Colors.black,
      );

      expect(result.length, 1);
      expect(result[0].value, completedDays.toDouble());
      expect(result[0].color, habitColor);
      expect(result[0].title, '$completedDays');
    });

    testWidgets('generatePieData 当剩余天数为负数时只显示完成部分', (tester) async {
      await _initializeScreenUtil(tester);

      final completedDays = 8;
      final remainingDays = -2;
      final habitColor = Colors.orange;

      final result = adapter.generatePieData(
        completedDays,
        remainingDays,
        habitColor,
        remainingColor: Colors.grey,
        completedForeground: Colors.black,
        remainingForeground: Colors.black,
      );

      expect(result.length, 1);
      expect(result[0].value, completedDays.toDouble());
    });

    // ---------- 滚动窗口（近 N 天）方法测试 ----------

    test('generateRollingTitles week 应返回 7 个标签', () {
      final titles = adapter.generateRollingTitles('week');
      expect(titles.length, 7);
      // 每个标签都形如 M/d
      for (final t in titles) {
        expect(t.contains('/'), true);
      }
    });

    test('generateRollingTitles month 应按周分桶生成标签', () {
      final titles = adapter.generateRollingTitles(
        'month',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(titles, ['4/1-5', '4/6-12', '4/13-19', '4/20-26', '4/27-30']);
    });

    test('generateRollingTitles year 应返回 12 个标签（稀疏 M月 格式）', () {
      final titles = adapter.generateRollingTitles(
        'year',
        range: DateTimeRange(
          start: DateTime(2024, 1, 1),
          end: DateTime(2024, 12, 31),
        ),
      );
      expect(titles.length, 12);
      // 首尾必须可见
      expect(titles[0].isNotEmpty, true);
      expect(titles[11].isNotEmpty, true);
      // 可见标签必须是「X月」格式（不带年份，不带斜杠）
      for (final t in titles) {
        if (t.isNotEmpty) {
          expect(t.endsWith('月'), true);
          expect(t.contains('/'), false);
        }
      }
      expect(titles.first, '1月');
      expect(titles.last, '12月');
    });

    test('generateRollingTitles year 最近 365 天应覆盖首尾部分月', () {
      final titles = adapter.generateRollingTitles(
        'year',
        range: DateTimeRange(
          start: DateTime(2024, 12, 9),
          end: DateTime(2025, 12, 8),
        ),
      );

      expect(titles.length, 13);
      expect(titles.first, '12月');
      expect(titles.last, '12月');
    });

    test('generateCompletionRateTitles month 应按周分桶生成标题', () {
      final titles = adapter.generateCompletionRateTitles(
        'month',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
        ),
        weekStartDay: WeekStartDay.monday,
      );
      expect(titles.isNotEmpty, true);
      expect(titles.first, '4/1-5');
    });

    test('generateRollingCompletionRateSpots week 对日习惯应返回 0/100', () {
      final habit = Habit(
        id: 'daily-week',
        name: '日习惯',
        colorValue: Colors.blue.toARGB32(),
        cycleType: CycleType.daily,
        dailyCompletionStatus: {
          DateTime(2026, 4, 1): true,
          DateTime(2026, 4, 3): true,
        },
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'week',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 7),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(spots.length, 7);
      expect(spots[0].y, 100);
      expect(spots[1].y, 0);
      expect(spots[2].y, 100);
    });

    test('generateRollingCompletionRateSpots 反向目标应按剩余额度计算', () {
      final habit = Habit(
        id: 'negative-weekly',
        name: '减少习惯',
        colorValue: Colors.red.toARGB32(),
        cycleType: CycleType.weekly,
        goalType: GoalType.negative,
        targetDays: 4,
        dailyCompletionStatus: {DateTime(2024, 4, 1): true},
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'month',
        range: DateTimeRange(
          start: DateTime(2024, 4, 1),
          end: DateTime(2024, 4, 7),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(spots.single.y, closeTo(75.0, 0.01));
    });

    test('generateRollingCompletionRateSpots month 对日习惯应返回每周平均完成率', () {
      final habit = Habit(
        id: 'daily-month',
        name: '日习惯',
        colorValue: Colors.blue.toARGB32(),
        cycleType: CycleType.daily,
        dailyCompletionStatus: {
          DateTime(2026, 4, 1): true,
          DateTime(2026, 4, 2): true,
          DateTime(2026, 4, 3): true,
        },
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'month',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(spots.isNotEmpty, true);
      expect(spots.first.y, closeTo(60.0, 0.01));
    });

    test('generateRollingCompletionRateSpots month 对周习惯应返回每周目标完成率', () {
      final habit = Habit(
        id: 'weekly-month',
        name: '周习惯',
        colorValue: Colors.green.toARGB32(),
        cycleType: CycleType.weekly,
        targetDays: 5,
        dailyCompletionStatus: {
          DateTime(2026, 4, 1): true,
          DateTime(2026, 4, 2): true,
          DateTime(2026, 4, 3): true,
        },
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'month',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(spots.first.y, closeTo(60.0, 0.01));
    });

    test('generateRollingCompletionRateSpots month 对月习惯应返回按周累计进度', () {
      final habit = Habit(
        id: 'monthly-month',
        name: '月习惯',
        colorValue: Colors.orange.toARGB32(),
        cycleType: CycleType.monthly,
        targetDays: 10,
        dailyCompletionStatus: {
          DateTime(2026, 4, 1): true,
          DateTime(2026, 4, 2): true,
          DateTime(2026, 4, 3): true,
          DateTime(2026, 4, 7): true,
          DateTime(2026, 4, 8): true,
        },
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'month',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(spots[0].y, closeTo(30.0, 0.01));
      expect(spots[1].y, closeTo(50.0, 0.01));
    });

    test('generateRollingCompletionRateSpots month 跨月时应按桶末日所在月重置', () {
      final habit = Habit(
        id: 'monthly-cross-month',
        name: '跨月月习惯',
        colorValue: Colors.orange.toARGB32(),
        cycleType: CycleType.monthly,
        targetDays: 10,
        dailyCompletionStatus: {
          DateTime(2024, 11, 1): true,
          DateTime(2024, 11, 11): true,
          DateTime(2024, 11, 25): true,
          DateTime(2024, 12, 1): true,
          DateTime(2024, 12, 2): true,
        },
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'month',
        range: DateTimeRange(
          start: DateTime(2024, 11, 9),
          end: DateTime(2024, 12, 8),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(spots.length, 5);
      expect(spots[2].y, closeTo(20.0, 0.01));
      // 11/25-12/1 这个跨月桶应使用 12 月目标周期，而不是被算成 0。
      expect(spots[3].y, closeTo(10.0, 0.01));
      expect(spots[4].y, closeTo(20.0, 0.01));
    });

    test('generateRollingCompletionRateSpots month 对年习惯跨年后应重置', () {
      final habit = Habit(
        id: 'annual-cross-year-month-view',
        name: '跨年年习惯',
        colorValue: Colors.purple.toARGB32(),
        cycleType: CycleType.annual,
        targetDays: 10,
        dailyCompletionStatus: {
          DateTime(2024, 12, 1): true,
          DateTime(2024, 12, 10): true,
          DateTime(2024, 12, 31): true,
          DateTime(2025, 1, 1): true,
          DateTime(2025, 1, 7): true,
        },
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'month',
        range: DateTimeRange(
          start: DateTime(2024, 12, 9),
          end: DateTime(2025, 1, 12),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      // 12/30-1/5 以桶末日 1/5 所在年份计算，只累计 2025 年记录。
      expect(spots[3].y, closeTo(10.0, 0.01));
      expect(spots[4].y, closeTo(20.0, 0.01));
    });

    test('generateRollingCompletionRateSpots year 对年习惯应返回按月累计进度', () {
      final habit = Habit(
        id: 'annual-year',
        name: '年习惯',
        colorValue: Colors.purple.toARGB32(),
        cycleType: CycleType.annual,
        targetDays: 12,
        dailyCompletionStatus: {
          DateTime(2026, 1, 1): true,
          DateTime(2026, 1, 2): true,
          DateTime(2026, 2, 1): true,
        },
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'year',
        range: DateTimeRange(
          start: DateTime(2026, 1, 1),
          end: DateTime(2026, 12, 31),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(spots.length, 12);
      expect(spots[0].y, closeTo(16.666, 0.01));
      expect(spots[1].y, closeTo(25.0, 0.01));
    });

    test(
      'generateRollingCompletionRateSpots year 最近 365 天应跨 13 月并在元旦重置年目标',
      () {
        final habit = Habit(
          id: 'annual-rolling-year',
          name: '滚动年习惯',
          colorValue: Colors.purple.toARGB32(),
          cycleType: CycleType.annual,
          targetDays: 12,
          dailyCompletionStatus: {
            DateTime(2024, 12, 10): true,
            DateTime(2024, 12, 20): true,
            DateTime(2025, 1, 1): true,
            DateTime(2025, 2, 1): true,
            DateTime(2025, 12, 1): true,
          },
        );

        final spots = adapter.generateRollingCompletionRateSpots(
          habit,
          'year',
          range: DateTimeRange(
            start: DateTime(2024, 12, 9),
            end: DateTime(2025, 12, 8),
          ),
          weekStartDay: WeekStartDay.monday,
        );

        expect(spots.length, 13);
        expect(spots[0].y, closeTo(16.666, 0.01));
        expect(spots[1].y, closeTo(8.333, 0.01));
        expect(spots[2].y, closeTo(16.666, 0.01));
        expect(spots.last.y, closeTo(25.0, 0.01));
      },
    );

    test('generateRollingCompletionRateSpots year 月目标应按完整自然月计算', () {
      final habit = Habit(
        id: 'monthly-rolling-year',
        name: '滚动年月习惯',
        colorValue: Colors.orange.toARGB32(),
        cycleType: CycleType.monthly,
        targetDays: 4,
        dailyCompletionStatus: {
          // 12/1 不在最近窗口中，但属于同一个自然月目标周期。
          DateTime(2024, 12, 1): true,
          DateTime(2024, 12, 10): true,
          DateTime(2025, 1, 1): true,
        },
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'year',
        range: DateTimeRange(
          start: DateTime(2024, 12, 9),
          end: DateTime(2025, 12, 8),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(spots.first.y, closeTo(50.0, 0.01));
      expect(spots[1].y, closeTo(25.0, 0.01));
    });

    test('generateRollingCompletionRateSpots year 周目标应使用完整自然周', () {
      final habit = Habit(
        id: 'weekly-partial-month',
        name: '周习惯',
        colorValue: Colors.green.toARGB32(),
        cycleType: CycleType.weekly,
        targetDays: 2,
        dailyCompletionStatus: {
          // 12/9 位于范围外，但与 12/10 同属一个周目标周期。
          DateTime(2024, 12, 9): true,
          DateTime(2024, 12, 10): true,
        },
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'year',
        range: DateTimeRange(
          start: DateTime(2024, 12, 10),
          end: DateTime(2024, 12, 31),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      // 12 月范围触及 4 个自然周，第一个周为 100%，其余为 0%。
      expect(spots.single.y, closeTo(25.0, 0.01));
    });

    test('getCompletionRateTooltipLabel 应返回百分比文案', () {
      final label = adapter.getCompletionRateTooltipLabel(
        0,
        60,
        'month',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(label.contains('完成率 60%'), true);
    });

    test('generateRollingCompletionRateSpots 无 targetDays 时应返回 0%', () {
      final habit = Habit(
        id: 'weekly-no-target',
        name: '周习惯',
        colorValue: Colors.red.toARGB32(),
        cycleType: CycleType.weekly,
      );

      final spots = adapter.generateRollingCompletionRateSpots(
        habit,
        'month',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(spots.isNotEmpty, true);
      for (final spot in spots) {
        expect(spot.y, 0.0);
      }
    });

    test('generateRollingTrendSpots week count 应逐条计数并兼容旧完成状态', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final habit = Habit(
        id: 'test',
        name: '测试习惯',
        colorValue: Colors.blue.toARGB32(),
        icon: 'run',
      );
      // 今天记录三次；dailyCompletionStatus 只表示今天有记录，不能把三次压成一次。
      habit.dailyCompletionStatus[today] = true;
      habit.trackingDurations[today] = const [
        Duration(minutes: 5),
        Duration(minutes: 10),
        Duration(minutes: 15),
      ];
      // 昨天是没有 trackingDurations 的旧数据，仍应回退为一次。
      habit.dailyCompletionStatus[today.subtract(const Duration(days: 1))] =
          true;

      final spots = adapter.generateRollingTrendSpots(habit, 'count', 'week');
      expect(spots.length, 7);
      // 最后一个点（index=6）对应今天
      expect(spots[6].y, 3.0);
      // 倒数第二个点（index=5）对应昨天
      expect(spots[5].y, 1.0);
      // 其他日期默认 0
      expect(spots[0].y, 0.0);
    });

    test('generateRollingTrendSpots month count 应按周聚合', () {
      final habit = Habit(
        id: 'test',
        name: '测试习惯',
        colorValue: Colors.blue.toARGB32(),
        icon: 'run',
        dailyCompletionStatus: {
          DateTime(2026, 4, 1): true,
          DateTime(2026, 4, 5): true,
          DateTime(2026, 4, 6): true,
        },
      );
      final spots = adapter.generateRollingTrendSpots(
        habit,
        'count',
        'month',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
        ),
        weekStartDay: WeekStartDay.monday,
      );

      expect(spots.length, 5);
      expect(spots[0].y, 2.0);
      expect(spots[1].y, 1.0);
      expect(spots.skip(2).every((spot) => spot.y == 0), true);
    });

    test('generateRollingTrendSpots year count 应按范围内自然月聚合', () {
      final habit = Habit(
        id: 'test',
        name: '测试习惯',
        colorValue: Colors.blue.toARGB32(),
        icon: 'run',
      );
      habit.dailyCompletionStatus[DateTime(2024, 12, 1)] = true;
      habit.trackingDurations[DateTime(2024, 12, 1)] = const [
        Duration(minutes: 1),
      ];
      habit.dailyCompletionStatus[DateTime(2024, 12, 10)] = true;
      habit.trackingDurations[DateTime(2024, 12, 10)] = const [
        Duration(minutes: 5),
        Duration(minutes: 10),
      ];
      habit.dailyCompletionStatus[DateTime(2025, 12, 9)] = true;

      final spots = adapter.generateRollingTrendSpots(
        habit,
        'count',
        'year',
        range: DateTimeRange(
          start: DateTime(2024, 12, 9),
          end: DateTime(2025, 12, 8),
        ),
      );
      expect(spots.length, 13);
      expect(spots.first.y, 2.0);
      expect(spots.last.y, 0.0);
    });

    test('generateRollingTrendSpots time 对不追踪时间的习惯返回全 0', () {
      final habit = Habit(
        id: 'test',
        name: '测试习惯',
        colorValue: Colors.blue.toARGB32(),
        icon: 'run',
        trackTime: false,
      );
      final weekSpots = adapter.generateRollingTrendSpots(
        habit,
        'time',
        'week',
      );
      final monthSpots = adapter.generateRollingTrendSpots(
        habit,
        'time',
        'month',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
        ),
        weekStartDay: WeekStartDay.monday,
      );
      final yearSpots = adapter.generateRollingTrendSpots(
        habit,
        'time',
        'year',
        range: DateTimeRange(
          start: DateTime(2024, 1, 1),
          end: DateTime(2024, 12, 31),
        ),
      );
      expect(weekSpots.length, 7);
      expect(monthSpots.length, 5);
      expect(yearSpots.length, 12);
      for (final s in [...weekSpots, ...monthSpots, ...yearSpots]) {
        expect(s.y, 0.0);
      }
    });

    test('getRollingTooltipLabel 应包含关键信息', () {
      final weekLabel = adapter.getRollingTooltipLabel('count', 6, 1.0, 'week');
      expect(weekLabel.contains('完成'), true);
      expect(weekLabel.contains('次'), true);

      final monthLabel = adapter.getRollingTooltipLabel(
        'time',
        0,
        15.0,
        'month',
        range: DateTimeRange(
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
        ),
        weekStartDay: WeekStartDay.monday,
      );
      expect(monthLabel.contains('4/1-5'), true);
      expect(monthLabel.contains('分钟'), true);

      final yearLabel = adapter.getRollingTooltipLabel(
        'count',
        11,
        2.0,
        'year',
      );
      expect(yearLabel.contains('/'), true);
      expect(yearLabel.contains('完成'), true);
    });
  });
}

Future<void> _initializeScreenUtil(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    const ScreenUtilInit(
      designSize: Size(375, 812),
      child: MaterialApp(home: SizedBox()),
    ),
  );
}
