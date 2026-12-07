import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:contrail/shared/utils/logger.dart';
import 'package:contrail/shared/utils/time_management_util.dart';
import 'package:contrail/features/sync/domain/local_sync_change_bus.dart';

enum TrendDateRangeMode { recent, fixed }

class PersonalizationProvider extends ChangeNotifier {
  static const String _weekStartDayKey = 'weekStartDay';
  static const String _autoSortHabitsByProgressKey =
      'habit_list_auto_sort_by_progress';
  static const String _trendDateRangeModeKey = 'trend_date_range_mode';

  // 默认周起始日为周一
  WeekStartDay _weekStartDay = WeekStartDay.monday;
  bool _autoSortHabitsByProgress = true;
  TrendDateRangeMode _trendDateRangeMode = TrendDateRangeMode.recent;

  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  WeekStartDay get weekStartDay => _weekStartDay;
  bool get autoSortHabitsByProgress => _autoSortHabitsByProgress;
  TrendDateRangeMode get trendDateRangeMode => _trendDateRangeMode;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// 初始化Provider，加载存储的设置
  Future<void> initialize() async {
    try {
      _setLoading(true);
      await _loadSettings();
    } catch (e) {
      logger.error('初始化个性化设置失败', e);
      _setError('加载设置失败');
    } finally {
      _setLoading(false);
    }
  }

  /// 加载设置
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedValue = prefs.getString(_weekStartDayKey);
      _autoSortHabitsByProgress =
          prefs.getBool(_autoSortHabitsByProgressKey) ?? true;
      final storedTrendDateRangeMode = prefs.getString(_trendDateRangeModeKey);

      if (storedValue != null) {
        _weekStartDay = WeekStartDay.values.firstWhere(
          (e) => e.name == storedValue,
          orElse: () => WeekStartDay.monday,
        );
      }
      if (storedTrendDateRangeMode != null) {
        _trendDateRangeMode = TrendDateRangeMode.values.firstWhere(
          (mode) => mode.name == storedTrendDateRangeMode,
          orElse: () => TrendDateRangeMode.recent,
        );
      }
    } catch (e) {
      logger.error('加载个性化设置失败', e);
      // 发生错误时使用默认值
      _weekStartDay = WeekStartDay.monday;
      _autoSortHabitsByProgress = true;
      _trendDateRangeMode = TrendDateRangeMode.recent;
    }
  }

  /// 设置周起始日
  Future<void> setWeekStartDay(WeekStartDay value) async {
    try {
      _setLoading(true);
      _weekStartDay = value;

      // 保存到本地存储
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_weekStartDayKey, value.name);
      LocalSyncChangeBus.instance.notifyChanged();

      notifyListeners();
      logger.info('周起始日设置已保存: ${value.name}');
    } catch (e) {
      logger.error('保存周起始日设置失败', e);
      _setError('保存设置失败');
    } finally {
      _setLoading(false);
    }
  }

  /// 设置习惯卡片是否自动按目标进度排序。
  Future<void> setAutoSortHabitsByProgress(bool value) async {
    try {
      _setLoading(true);
      _autoSortHabitsByProgress = value;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_autoSortHabitsByProgressKey, value);
      LocalSyncChangeBus.instance.notifyChanged();

      notifyListeners();
      logger.info('习惯卡片自动排序设置已保存: $value');
    } catch (e) {
      logger.error('保存习惯卡片自动排序设置失败', e);
      _setError('保存设置失败');
    } finally {
      _setLoading(false);
    }
  }

  /// 设置趋势图使用滚动的最近时间范围，还是固定自然周期。
  Future<void> setTrendDateRangeMode(TrendDateRangeMode value) async {
    try {
      _setLoading(true);
      _trendDateRangeMode = value;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_trendDateRangeModeKey, value.name);
      LocalSyncChangeBus.instance.notifyChanged();

      notifyListeners();
      logger.info('趋势时间范围设置已保存: ${value.name}');
    } catch (e) {
      logger.error('保存趋势时间范围设置失败', e);
      _setError('保存设置失败');
    } finally {
      _setLoading(false);
    }
  }

  /// 获取系统默认的周起始日
  static WeekStartDay getSystemDefaultWeekStartDay() {
    // 许多国家默认以周一为一周的开始
    // 但为了兼容性，我们使用周一作为默认值
    return WeekStartDay.monday;
  }

  /// 检查设置是否已初始化
  Future<bool> hasSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_weekStartDayKey) ||
        prefs.containsKey(_autoSortHabitsByProgressKey) ||
        prefs.containsKey(_trendDateRangeModeKey);
  }

  /// 重置所有设置到默认值
  Future<void> resetToDefaults() async {
    try {
      _setLoading(true);

      _weekStartDay = WeekStartDay.monday;
      _autoSortHabitsByProgress = true;
      _trendDateRangeMode = TrendDateRangeMode.recent;

      // 清除存储的设置
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_weekStartDayKey);
      await prefs.remove(_autoSortHabitsByProgressKey);
      await prefs.remove(_trendDateRangeModeKey);
      LocalSyncChangeBus.instance.notifyChanged();

      notifyListeners();
      logger.info('个性化设置已重置到默认值');
    } catch (e) {
      logger.error('重置个性化设置失败', e);
      _setError('重置设置失败');
    } finally {
      _setLoading(false);
    }
  }

  // 私有辅助方法
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
