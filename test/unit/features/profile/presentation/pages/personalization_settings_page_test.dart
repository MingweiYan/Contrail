import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:contrail/core/state/theme_provider.dart';
import 'package:contrail/features/profile/presentation/pages/personalization_settings_page.dart';
import 'package:contrail/features/profile/presentation/providers/personalization_provider.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('PersonalizationSettingsPage', () {
    testWidgets('应该显示标题和周起始日设置', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, child) => MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider(create: (_) => PersonalizationProvider()),
            ],
            child: MaterialApp(home: child),
          ),
          child: const PersonalizationSettingsPage(),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('个性化设置'), findsOneWidget);
      expect(find.text('每周第一天'), findsOneWidget);
      expect(find.text('趋势时间范围'), findsOneWidget);
      expect(find.text('习惯卡片排序'), findsOneWidget);

      tester.view.reset();
    });

    testWidgets('应该保存习惯卡片自动排序开关', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;

      final personalizationProvider = PersonalizationProvider();
      await personalizationProvider.initialize();
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, child) => MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider.value(value: personalizationProvider),
            ],
            child: MaterialApp(home: child),
          ),
          child: const PersonalizationSettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('habit-auto-sort-switch')));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('habit_list_auto_sort_by_progress'), false);
      expect(personalizationProvider.autoSortHabitsByProgress, false);

      tester.view.reset();
    });

    testWidgets('趋势时间范围默认最近并可切换为固定', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;

      final personalizationProvider = PersonalizationProvider();
      await personalizationProvider.initialize();
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, child) => MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider.value(value: personalizationProvider),
            ],
            child: MaterialApp(home: child),
          ),
          child: const PersonalizationSettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        personalizationProvider.trendDateRangeMode,
        TrendDateRangeMode.recent,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('trend-range-fixed-option')),
      );
      await tester.tap(find.byKey(const ValueKey('trend-range-fixed-option')));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('trend_date_range_mode'), 'fixed');
      expect(
        personalizationProvider.trendDateRangeMode,
        TrendDateRangeMode.fixed,
      );

      tester.view.reset();
    });

    testWidgets('应该显示周天和周一选项', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, child) => MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider(create: (_) => PersonalizationProvider()),
            ],
            child: MaterialApp(home: child),
          ),
          child: const PersonalizationSettingsPage(),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('周天'), findsOneWidget);
      expect(find.text('周一'), findsOneWidget);

      tester.view.reset();
    });

    testWidgets('应该显示说明文字', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, child) => MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider(create: (_) => PersonalizationProvider()),
            ],
            child: MaterialApp(home: child),
          ),
          child: const PersonalizationSettingsPage(),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('选择每周的起始日期，影响日历显示和周统计数据'), findsOneWidget);

      tester.view.reset();
    });

    testWidgets('应该显示自动保存提示', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, child) => MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider(create: (_) => PersonalizationProvider()),
            ],
            child: MaterialApp(home: child),
          ),
          child: const PersonalizationSettingsPage(),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('设置会自动保存并在下次应用启动时生效'), findsOneWidget);

      tester.view.reset();
    });
  });
}
