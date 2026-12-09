import 'package:go_router/go_router.dart';
import 'package:contrail/features/statistics/presentation/pages/period_review_page.dart';
import 'package:contrail/features/statistics/presentation/pages/statistics_page.dart';
import 'package:contrail/features/statistics/presentation/pages/stats_share_result_page.dart'
    show KeepAliveStatsResultPage; // 导入KeepAliveStatsResultPage

class StatisticsRoutes {
  static const String root = 'statistics';
  static const String review = 'statistics/review';
  static const String result = 'statistics/result';

  static List<GoRoute> get routes => [
    GoRoute(path: root, builder: (context, state) => StatisticsPage()),
    GoRoute(
      path: review,
      builder: (context, state) => const PeriodReviewPage(),
    ),
    GoRoute(
      path: result,
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        final statisticsData =
            extra?['statisticsData'] as Map<String, dynamic>?;
        final periodType = extra?['periodType'] as String?;
        final anchorDate = DateTime.tryParse(
          extra?['anchorDate'] as String? ?? '',
        );
        return KeepAliveStatsResultPage(
          statisticsData: statisticsData,
          periodType: periodType,
          anchorDate: anchorDate,
        );
      },
    ),
  ];
}
