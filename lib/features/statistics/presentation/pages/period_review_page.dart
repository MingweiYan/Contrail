import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:contrail/features/habit/presentation/providers/habit_provider.dart';
import 'package:contrail/features/profile/presentation/providers/personalization_provider.dart';
import 'package:contrail/features/statistics/domain/models/period_review_data.dart';
import 'package:contrail/features/statistics/domain/services/period_review_service.dart';
import 'package:contrail/shared/models/cycle_type.dart';
import 'package:contrail/shared/utils/page_layout_constants.dart';
import 'package:contrail/shared/utils/theme_helper.dart';
import 'package:contrail/shared/widgets/scroll_to_top_fab.dart';

class PeriodReviewPage extends StatefulWidget {
  const PeriodReviewPage({super.key, this.reviewService});

  final PeriodReviewService? reviewService;

  @override
  State<PeriodReviewPage> createState() => _PeriodReviewPageState();
}

class _PeriodReviewPageState extends State<PeriodReviewPage> {
  final ScrollController _scrollController = ScrollController();
  late final PeriodReviewService _reviewService;

  @override
  void initState() {
    super.initState();
    _reviewService = widget.reviewService ?? PeriodReviewService();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final habits = context.watch<HabitProvider>().habits;
    final weekStartDay = context.watch<PersonalizationProvider>().weekStartDay;
    final data = _reviewService.build(habits, weekStartDay: weekStartDay);

    return Scaffold(
      floatingActionButton: ScrollToTopFab(controller: _scrollController),
      body: Container(
        decoration:
            ThemeHelper.generateBackgroundDecoration(context) ??
            BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor),
        child: SafeArea(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: HeroHeaderPageConstants.mainPagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                if (data.habits.isEmpty)
                  _buildContentSection(_buildEmptyState(context))
                else ...[
                  _buildContentSection(_buildOverview(context, data)),
                  _buildContentSection(
                    _buildRankingPanel(
                      context,
                      title: '表现最佳 Top 3',
                      subtitle: '按当前周期归一化进展排序',
                      icon: Icons.emoji_events_outlined,
                      items: data.bestHabits,
                      highlightBest: true,
                    ),
                  ),
                  _buildContentSection(
                    _buildRankingPanel(
                      context,
                      title: '需要关注 Top 3',
                      subtitle: '当前进展较低，适合优先补齐',
                      icon: Icons.flag_outlined,
                      items: data.worstHabits,
                      highlightBest: false,
                    ),
                  ),
                ],
                SizedBox(height: PeriodReviewPageConstants.bottomSpacing),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final visualTheme = ThemeHelper.visualTheme(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: ThemeHelper.heroDecoration(context, radius: 28.r),
      child: Row(
        children: [
          _buildHeaderAction(
            context,
            icon: Icons.arrow_back_rounded,
            label: '返回',
            onTap: () => Navigator.of(context).maybePop(),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '周期回顾',
                  style: TextStyle(
                    fontSize: AppTypographyConstants.secondaryHeroTitleFontSize,
                    fontWeight: FontWeight.w900,
                    color: visualTheme.heroForeground,
                  ),
                ),
                SizedBox(height: 5.h),
                Text(
                  '按每个习惯自己的周期，看当前进展、环比与同比',
                  style: TextStyle(
                    fontSize:
                        AppTypographyConstants.secondaryHeroSubtitleFontSize,
                    color: visualTheme.heroSecondaryForeground,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final color = ThemeHelper.visualTheme(context).heroForeground;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15.r),
        child: Ink(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 11.h),
          decoration: ThemeHelper.heroControlDecoration(context, radius: 15.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18.sp, color: color),
              SizedBox(height: 4.h),
              Text(
                label,
                style: TextStyle(
                  fontSize: AppTypographyConstants.secondaryHeroButtonFontSize,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContentSection(Widget child) {
    return Padding(
      padding: PeriodReviewPageConstants.contentMargin,
      child: child,
    );
  }

  Widget _buildOverview(BuildContext context, PeriodReviewData data) {
    final percent = (data.averageProgress * 100).round();
    final primary = Theme.of(context).colorScheme.primary;
    return _buildPanel(
      context,
      title: '当前整体进展',
      subtitle: '${data.habits.length} 个目标已统一换算到 0%～100%',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: 34.sp,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: primary,
                ),
              ),
              SizedBox(width: 8.w),
              Padding(
                padding: EdgeInsets.only(bottom: 2.h),
                child: Text(
                  '平均进展',
                  style: TextStyle(
                    fontSize: AppTypographyConstants.panelSubtitleFontSize,
                    fontWeight: FontWeight.w700,
                    color: ThemeHelper.onBackground(
                      context,
                    ).withValues(alpha: 0.58),
                  ),
                ),
              ),
              const Spacer(),
              if (data.overachievedCount > 0)
                _buildStatusBadge(
                  context,
                  icon: Icons.workspace_premium_outlined,
                  text: '${data.overachievedCount} 个超额完成',
                  color: primary,
                ),
            ],
          ),
          SizedBox(height: 12.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(999.r),
            child: LinearProgressIndicator(
              minHeight: 10.h,
              value: data.averageProgress.clamp(0, 1),
              color: primary,
              backgroundColor: primary.withValues(alpha: 0.12),
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            '当前周期只统计到今天；环比和同比也对齐到相同进度。',
            style: TextStyle(
              height: 1.45,
              fontSize: AppTypographyConstants.panelSubtitleFontSize,
              color: ThemeHelper.onBackground(context).withValues(alpha: 0.58),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankingPanel(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required List<PeriodReviewHabitData> items,
    required bool highlightBest,
  }) {
    return _buildPanel(
      context,
      title: title,
      subtitle: subtitle,
      titleIcon: icon,
      child: Column(
        children: _withItemSpacing([
          for (var index = 0; index < items.length; index++)
            _buildHabitReviewCard(
              context,
              habit: items[index],
              rank: index + 1,
              highlightBest: highlightBest,
            ),
        ]),
      ),
    );
  }

  Widget _buildHabitReviewCard(
    BuildContext context, {
    required PeriodReviewHabitData habit,
    required int rank,
    required bool highlightBest,
  }) {
    final percent = (habit.currentProgress * 100).round();
    final rankColor = highlightBest
        ? habit.color
        : Theme.of(context).colorScheme.error;
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: ThemeHelper.visualTheme(context).panelSecondaryColor,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: ThemeHelper.visualTheme(context).panelBorderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28.w,
                height: 28.w,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: rankColor.withValues(alpha: 0.13),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$rank',
                  style: TextStyle(
                    fontSize: AppTypographyConstants.chartLegendFontSize,
                    fontWeight: FontWeight.w900,
                    color: rankColor,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  habit.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTypographyConstants.panelTitleFontSize,
                    fontWeight: FontWeight.w900,
                    color: ThemeHelper.onBackground(context),
                  ),
                ),
              ),
              _buildCycleBadge(context, habit.cycleType),
              SizedBox(width: 8.w),
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: AppTypographyConstants.chartStatValueFontSize,
                  fontWeight: FontWeight.w900,
                  color: habit.color,
                ),
              ),
            ],
          ),
          SizedBox(height: 11.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(999.r),
            child: LinearProgressIndicator(
              minHeight: 9.h,
              value: habit.currentProgress.clamp(0, 1),
              color: habit.color,
              backgroundColor: habit.color.withValues(alpha: 0.12),
            ),
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 7.w,
            runSpacing: 7.h,
            children: [
              if (habit.comparisonsShareBaseline)
                _buildDeltaBadge(
                  context,
                  label: '环比 / 同比',
                  delta: habit.periodOverPeriodDelta,
                )
              else ...[
                _buildDeltaBadge(
                  context,
                  label: '环比',
                  delta: habit.periodOverPeriodDelta,
                ),
                _buildDeltaBadge(
                  context,
                  label: '同比',
                  delta: habit.yearOverYearDelta,
                ),
              ],
              if (habit.isOverachieved)
                _buildStatusBadge(
                  context,
                  icon: Icons.workspace_premium_outlined,
                  text: '超额完成',
                  color: habit.color,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCycleBadge(BuildContext context, CycleType cycleType) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: ThemeHelper.onBackground(context).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: Text(
        _cycleLabel(cycleType),
        style: TextStyle(
          fontSize: AppTypographyConstants.panelSubtitleFontSize,
          fontWeight: FontWeight.w700,
          color: ThemeHelper.onBackground(context).withValues(alpha: 0.62),
        ),
      ),
    );
  }

  Widget _buildDeltaBadge(
    BuildContext context, {
    required String label,
    required double delta,
  }) {
    final points = (delta * 100).round();
    final color = points > 0
        ? Theme.of(context).colorScheme.primary
        : points < 0
        ? Theme.of(context).colorScheme.error
        : ThemeHelper.onBackground(context).withValues(alpha: 0.58);
    final value = points == 0
        ? '持平'
        : points > 0
        ? '+$points 个百分点'
        : '$points 个百分点';
    return _buildStatusBadge(
      context,
      icon: points > 0
          ? Icons.trending_up_rounded
          : points < 0
          ? Icons.trending_down_rounded
          : Icons.trending_flat_rounded,
      text: '$label $value',
      color: color,
    );
  }

  Widget _buildStatusBadge(
    BuildContext context, {
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14.sp, color: color),
          SizedBox(width: 4.w),
          Text(
            text,
            style: TextStyle(
              fontSize: AppTypographyConstants.panelSubtitleFontSize,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return _buildPanel(
      context,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 28.h),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.track_changes_outlined,
                size: 38.sp,
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.72),
              ),
              SizedBox(height: 12.h),
              Text(
                '还没有可回顾的目标',
                style: TextStyle(
                  fontSize: AppTypographyConstants.panelTitleFontSize,
                  fontWeight: FontWeight.w900,
                  color: ThemeHelper.onBackground(context),
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                '为习惯设置周期和目标后，这里会自动生成归一化回顾。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  height: 1.45,
                  fontSize: AppTypographyConstants.panelSubtitleFontSize,
                  color: ThemeHelper.onBackground(
                    context,
                  ).withValues(alpha: 0.56),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(
    BuildContext context, {
    required Widget child,
    String? title,
    String? subtitle,
    IconData? titleIcon,
  }) {
    return Container(
      width: double.infinity,
      padding: PeriodReviewPageConstants.panelPadding,
      decoration: ThemeHelper.panelDecoration(context, radius: 16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (titleIcon != null) ...[
                  Icon(
                    titleIcon,
                    size: 20.sp,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  SizedBox(width: 8.w),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: AppTypographyConstants.sectionTitleFontSize,
                          fontWeight: FontWeight.w900,
                          color: ThemeHelper.onBackground(context),
                        ),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: 4.h),
                        Text(
                          subtitle,
                          style: TextStyle(
                            height: 1.4,
                            fontSize:
                                AppTypographyConstants.panelSubtitleFontSize,
                            color: ThemeHelper.onBackground(
                              context,
                            ).withValues(alpha: 0.56),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: PeriodReviewPageConstants.sectionSpacing),
          ],
          child,
        ],
      ),
    );
  }

  List<Widget> _withItemSpacing(List<Widget> widgets) {
    return [
      for (var index = 0; index < widgets.length; index++) ...[
        widgets[index],
        if (index != widgets.length - 1)
          SizedBox(height: PeriodReviewPageConstants.itemSpacing),
      ],
    ];
  }

  String _cycleLabel(CycleType cycleType) {
    return switch (cycleType) {
      CycleType.daily => '每日',
      CycleType.weekly => '每周',
      CycleType.monthly => '每月',
      CycleType.annual => '每年',
    };
  }
}
