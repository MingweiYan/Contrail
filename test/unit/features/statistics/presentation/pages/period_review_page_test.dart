import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:contrail/features/habit/presentation/providers/habit_provider.dart';
import 'package:contrail/features/profile/presentation/providers/personalization_provider.dart';
import 'package:contrail/features/statistics/domain/services/period_review_service.dart';
import 'package:contrail/features/statistics/presentation/pages/period_review_page.dart';
import 'package:contrail/shared/models/cycle_type.dart';
import 'package:contrail/shared/models/habit.dart';
import 'package:contrail/shared/theme/visual_theme_definitions.dart';

class MockHabitProvider extends Mock implements HabitProvider {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('周期回顾直接展示归一化 Top 3，不提供时间选择和翻页', (tester) async {
    tester.view.physicalSize = const Size(375, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final habitProvider = MockHabitProvider();
    final habit = Habit(
      id: 'read',
      name: '阅读',
      cycleType: CycleType.weekly,
      targetDays: 4,
      dailyCompletionStatus: {
        DateTime(2026, 11, 2): true,
        DateTime(2026, 11, 4): true,
        DateTime(2026, 10, 26): true,
        DateTime(2025, 11, 4): true,
      },
    );
    when(() => habitProvider.habits).thenReturn([habit]);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, child) => MultiProvider(
          providers: [
            ChangeNotifierProvider<HabitProvider>.value(value: habitProvider),
            ChangeNotifierProvider(create: (_) => PersonalizationProvider()),
          ],
          child: MaterialApp(
            theme: buildVisualThemes().first.lightTheme,
            home: PeriodReviewPage(
              reviewService: PeriodReviewService(
                now: () => DateTime(2026, 11, 5, 12),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('当前整体进展'), findsOneWidget);
    expect(find.text('表现最佳 Top 3'), findsOneWidget);
    expect(find.text('需要关注 Top 3'), findsOneWidget);
    expect(find.text('50%'), findsNWidgets(3));
    expect(find.textContaining('环比'), findsWidgets);
    expect(find.textContaining('同比'), findsWidgets);

    expect(find.byTooltip('上一个周期'), findsNothing);
    expect(find.byTooltip('下一个周期'), findsNothing);
    expect(find.text('投入结构'), findsNothing);
    expect(find.text('时间规律'), findsNothing);
  });
}
