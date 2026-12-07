import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:contrail/features/statistics/presentation/providers/statistics_provider.dart';
import 'package:contrail/shared/models/habit.dart';
import 'package:contrail/shared/models/cycle_type.dart';
import 'package:contrail/shared/utils/time_management_util.dart';

void main() {
  group('StatisticsProvider', () {
    late StatisticsProvider provider;

    setUp(() {
      provider = StatisticsProvider();
    });

    test('初始化时应该有正确的默认值', () {
      expect(provider.detailSelectedYear, isNotNull);
      expect(provider.detailSelectedMonth, isNotNull);
      expect(provider.isHabitVisible, isNull);
      expect(provider.isRollingWindow, isTrue);
    });

    test('最近模式应从今天向前生成一周、一月和一年范围', () {
      final today = TimeManagementUtil.dateOnly(DateTime.now());
      final expectations = {'week': 7, 'month': 30, 'year': 365};

      for (final entry in expectations.entries) {
        provider.setTrendSelectedPeriod(entry.key);
        final range = provider.getTrendDateRange();

        expect(range.end, today);
        expect(
          range.start,
          TimeManagementUtil.addCalendarDays(today, -(entry.value - 1)),
        );
      }
    });

    test('固定模式应返回完整自然月和自然年', () {
      provider.setTrendSelectedPeriod('month');
      provider.navigateToPreviousTimeUnit();
      provider.setTrendSelectedYear(2024);
      provider.setTrendSelectedMonth(2);

      final monthRange = provider.getTrendDateRange();
      expect(monthRange.start, DateTime(2024, 2, 1));
      expect(monthRange.end, DateTime(2024, 2, 29));

      provider.setTrendSelectedPeriod('year');
      provider.navigateToPreviousTimeUnit();
      provider.setTrendSelectedYear(2024);
      final yearRange = provider.getTrendDateRange();
      expect(yearRange.start, DateTime(2024, 1, 1));
      expect(yearRange.end, DateTime(2024, 12, 31));
    });

    test('最近窗口向左进入当前自然周期，向右回到最近窗口', () {
      for (final period in ['week', 'month', 'year']) {
        final periodProvider = StatisticsProvider();
        periodProvider.setTrendSelectedPeriod(period);
        final currentSelection = (
          periodProvider.trendSelectedYear,
          periodProvider.trendSelectedMonth,
          periodProvider.trendSelectedWeek,
        );

        expect(periodProvider.isRollingWindow, isTrue, reason: period);

        periodProvider.navigateToPreviousTimeUnit();
        expect(periodProvider.isRollingWindow, isFalse, reason: period);
        expect(
          (
            periodProvider.trendSelectedYear,
            periodProvider.trendSelectedMonth,
            periodProvider.trendSelectedWeek,
          ),
          currentSelection,
          reason: period,
        );
        expect(
          periodProvider.getTrendDateRange(),
          periodProvider.getSelectedDateRange(),
          reason: period,
        );

        periodProvider.navigateToPreviousTimeUnit();
        expect(
          (
            periodProvider.trendSelectedYear,
            periodProvider.trendSelectedMonth,
            periodProvider.trendSelectedWeek,
          ),
          isNot(currentSelection),
          reason: period,
        );

        periodProvider.navigateToNextTimeUnit();
        expect(periodProvider.isRollingWindow, isFalse, reason: period);
        expect(
          (
            periodProvider.trendSelectedYear,
            periodProvider.trendSelectedMonth,
            periodProvider.trendSelectedWeek,
          ),
          currentSelection,
          reason: period,
        );

        periodProvider.navigateToNextTimeUnit();
        expect(periodProvider.isRollingWindow, isTrue, reason: period);
        expect(periodProvider.canGoNextTimeUnit, isFalse, reason: period);
      }
    });

    test('应该能设置明细视图的年份', () {
      final newYear = 2025;
      provider.setDetailSelectedYear(newYear);

      expect(provider.detailSelectedYear, newYear);
    });

    test('应该能设置明细视图的月份', () {
      final newMonth = 6;
      provider.setDetailSelectedMonth(newMonth);

      expect(provider.detailSelectedMonth, newMonth);
    });

    test('应该能初始化习惯可见性', () {
      final habits = [
        Habit(
          id: '1',
          name: '习惯1',
          colorValue: Colors.blue.toARGB32(),
          icon: 'run',
        ),
        Habit(
          id: '2',
          name: '习惯2',
          colorValue: Colors.green.toARGB32(),
          icon: 'read',
        ),
      ];

      provider.initializeHabitVisibility(habits);

      expect(provider.isHabitVisible, isNotNull);
      expect(provider.isHabitVisible!.length, 2);
      expect(provider.isHabitVisible![0], true);
      expect(provider.isHabitVisible![1], true);
    });

    test('全选时点击一项应该只选中该习惯', () {
      final habits = [
        Habit(
          id: '1',
          name: '习惯1',
          colorValue: Colors.blue.toARGB32(),
          icon: 'run',
        ),
        Habit(
          id: '2',
          name: '习惯2',
          colorValue: Colors.green.toARGB32(),
          icon: 'read',
        ),
      ];

      provider.initializeHabitVisibility(habits);
      provider.toggleHabitVisibility(0);

      expect(provider.isHabitVisible, [true, false]);
    });

    test('单选时点击另一项应该累加为多选', () {
      final habits = [
        Habit(id: '1', name: '习惯1'),
        Habit(id: '2', name: '习惯2'),
        Habit(id: '3', name: '习惯3'),
      ];

      provider.initializeHabitVisibility(habits);
      provider.toggleHabitVisibility(0);
      provider.toggleHabitVisibility(1);

      expect(provider.isHabitVisible, [true, true, false]);
    });

    test('多选时点击已选项应该取消该项', () {
      final habits = [
        Habit(id: '1', name: '习惯1'),
        Habit(id: '2', name: '习惯2'),
        Habit(id: '3', name: '习惯3'),
      ];

      provider.initializeHabitVisibility(habits);
      provider.toggleHabitVisibility(0);
      provider.toggleHabitVisibility(1);
      provider.toggleHabitVisibility(0);

      expect(provider.isHabitVisible, [false, true, false]);
    });

    test('逐个选择到全部后点击已选项应该取消该项', () {
      final habits = [Habit(id: '1', name: '习惯1'), Habit(id: '2', name: '习惯2')];

      provider.initializeHabitVisibility(habits);
      provider.toggleHabitVisibility(0);
      provider.toggleHabitVisibility(1);
      provider.toggleHabitVisibility(0);

      expect(provider.isHabitVisible, [false, true]);
    });

    test('取消最后一个显式选择时应该恢复全选', () {
      final habits = [
        Habit(id: '1', name: '习惯1'),
        Habit(id: '2', name: '习惯2'),
        Habit(id: '3', name: '习惯3'),
      ];

      provider.initializeHabitVisibility(habits);
      provider.toggleHabitVisibility(1);
      provider.toggleHabitVisibility(1);

      expect(provider.isHabitVisible, [true, true, true]);
    });

    test('切换不存在的习惯索引应该不做任何事', () {
      final habits = [
        Habit(
          id: '1',
          name: '习惯1',
          colorValue: Colors.blue.toARGB32(),
          icon: 'run',
        ),
      ];

      provider.initializeHabitVisibility(habits);
      final originalValue = provider.isHabitVisible![0];

      provider.toggleHabitVisibility(999);
      expect(provider.isHabitVisible![0], originalValue);
    });

    test('应该能导航到明细视图的上个月', () {
      provider.setDetailSelectedYear(2024);
      provider.setDetailSelectedMonth(3);

      provider.navigateToDetailPreviousMonth();

      expect(provider.detailSelectedMonth, 2);
    });

    test('从1月导航到上个月应该变成去年12月', () {
      provider.setDetailSelectedYear(2024);
      provider.setDetailSelectedMonth(1);

      provider.navigateToDetailPreviousMonth();

      expect(provider.detailSelectedYear, 2023);
      expect(provider.detailSelectedMonth, 12);
    });

    test('应该能导航到明细视图的下个月', () {
      provider.setDetailSelectedYear(2024);
      provider.setDetailSelectedMonth(3);

      provider.navigateToDetailNextMonth();

      expect(provider.detailSelectedMonth, 4);
    });

    test('从12月导航到下个月应该变成明年1月', () {
      provider.setDetailSelectedYear(2024);
      provider.setDetailSelectedMonth(12);

      provider.navigateToDetailNextMonth();

      expect(provider.detailSelectedYear, 2025);
      expect(provider.detailSelectedMonth, 1);
    });

    test('getCurrentPeriodLabel 应该返回正确的标签', () {
      expect(provider.getCurrentPeriodLabel(CycleType.weekly, 'week'), '本周');
      expect(provider.getCurrentPeriodLabel(CycleType.monthly, 'month'), '本月');
      expect(provider.getCurrentPeriodLabel(CycleType.daily, 'year'), '本年');
      expect(provider.getCurrentPeriodLabel(CycleType.daily, 'week'), '本周');
      expect(provider.getCurrentPeriodLabel(CycleType.daily, 'month'), '本月');
    });
  });
}
