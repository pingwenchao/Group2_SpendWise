import 'package:flutter/foundation.dart';

import '../data/local/prefs_service.dart';
import '../models/user_profile.dart';
import '../utils/formatters.dart';

/// Feature & quota limits associated with a SpendWise [PlanTier].
///
/// A `null` numeric limit means unlimited usage.
class TierLimits {
  final int? maxCloudSyncTransactions;
  final int? maxSavingsGoals;
  final int? maxRecurringRules;
  final int? maxGroups;
  final int maxMembersPerGroup;
  final int? monthlyAiChats;
  final int? monthlyAiScans;
  final bool allowCsvExport;
  final bool allowPdfExport;
  final bool allowBudgetAlerts;
  final bool allowCloudThumbnails;
  final bool allowUltraAnomalyDiagnosis;

  const TierLimits({
    required this.maxCloudSyncTransactions,
    required this.maxSavingsGoals,
    required this.maxRecurringRules,
    required this.maxGroups,
    required this.maxMembersPerGroup,
    required this.monthlyAiChats,
    required this.monthlyAiScans,
    required this.allowCsvExport,
    required this.allowPdfExport,
    required this.allowBudgetAlerts,
    required this.allowCloudThumbnails,
    required this.allowUltraAnomalyDiagnosis,
  });

  bool canCreateGoal(int currentGoalCount) =>
      maxSavingsGoals == null || currentGoalCount < maxSavingsGoals!;

  bool canCreateRecurringRule(int currentRuleCount) =>
      maxRecurringRules == null || currentRuleCount < maxRecurringRules!;

  bool canJoinOrCreateGroup(int currentGroupCount) =>
      maxGroups == null || currentGroupCount < maxGroups!;
}

/// Snapshot of a user's active tier limits and monthly AI usage counters.
class QuotaSnapshot {
  final String uid;
  final PlanTier tier;
  final TierLimits limits;
  final int aiChatsUsed;
  final int aiScansUsed;
  final String monthKey;

  const QuotaSnapshot({
    required this.uid,
    required this.tier,
    required this.limits,
    required this.aiChatsUsed,
    required this.aiScansUsed,
    required this.monthKey,
  });

  int? get aiChatsRemaining => limits.monthlyAiChats == null
      ? null
      : (limits.monthlyAiChats! - aiChatsUsed).clamp(0, limits.monthlyAiChats!);

  int? get aiScansRemaining => limits.monthlyAiScans == null
      ? null
      : (limits.monthlyAiScans! - aiScansUsed).clamp(0, limits.monthlyAiScans!);

  bool get canUseAiChat =>
      limits.monthlyAiChats == null || aiChatsUsed < limits.monthlyAiChats!;

  bool get canUseAiScan =>
      limits.monthlyAiScans == null || aiScansUsed < limits.monthlyAiScans!;

  bool canCreateGoal(int currentGoalCount) =>
      limits.maxSavingsGoals == null ||
      currentGoalCount < limits.maxSavingsGoals!;

  bool canCreateRecurringRule(int currentRuleCount) =>
      limits.canCreateRecurringRule(currentRuleCount);

  bool canJoinOrCreateGroup(int currentGroupCount) =>
      limits.canJoinOrCreateGroup(currentGroupCount);

  bool canSyncTransactionCount(int activeTxCount) =>
      limits.maxCloudSyncTransactions == null ||
      activeTxCount <= limits.maxCloudSyncTransactions!;

  String formatChatBadge({String unlimitedLabel = 'Unlimited'}) =>
      limits.monthlyAiChats == null
          ? unlimitedLabel
          : '$aiChatsUsed/${limits.monthlyAiChats}';

  String formatScanBadge({String unlimitedLabel = 'Unlimited'}) =>
      limits.monthlyAiScans == null
          ? unlimitedLabel
          : '$aiScansUsed/${limits.monthlyAiScans}';

  String formatChatRemainingBadge({
    required String unlimitedLabel,
    required String Function(int remaining, int limit) formatLeft,
  }) =>
      limits.monthlyAiChats == null
          ? unlimitedLabel
          : formatLeft(aiChatsRemaining ?? 0, limits.monthlyAiChats!);

  String formatScanRemainingBadge({
    required String unlimitedLabel,
    required String Function(int remaining, int limit) formatLeft,
  }) =>
      limits.monthlyAiScans == null
          ? unlimitedLabel
          : formatLeft(aiScansRemaining ?? 0, limits.monthlyAiScans!);
}

/// Manages 3-tier membership limits, per-UID monthly AI usage counters, and
/// the optional user-supplied BYOK Gemini API key in [PrefsService].
class QuotaService extends ChangeNotifier {
  static const int freeMaxCloudSyncTransactions = 50;
  static const int freeMaxGoals = 1;
  static const int proMaxGoals = 5;
  static const int freeMaxRecurringRules = 2;
  static const int freeMaxGroups = 1;
  static const int proMaxGroups = 3;
  static const int freeMaxMembersPerGroup = 4;
  static const int proMaxMembersPerGroup = 8;
  static const int ultraMaxMembersPerGroup = 20;
  static const int freeMonthlyAiChats = 3;
  static const int proMonthlyAiChats = 30;
  static const int freeMonthlyAiScans = 2;
  static const int proMonthlyAiScans = 15;

  final PrefsService _prefsService;
  final DateTime Function() _nowProvider;

  QuotaSnapshot? _snapshot;
  String? _customApiKey;
  bool _isDisposed = false;

  QuotaService({
    required this._prefsService,
    DateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? DateTime.now;

  QuotaSnapshot? get currentSnapshot => _snapshot;

  String? get cachedCustomApiKey => _customApiKey;

  static TierLimits limitsFor(PlanTier tier) => switch (tier) {
        PlanTier.free => const TierLimits(
            maxCloudSyncTransactions: freeMaxCloudSyncTransactions,
            maxSavingsGoals: freeMaxGoals,
            maxRecurringRules: freeMaxRecurringRules,
            maxGroups: freeMaxGroups,
            maxMembersPerGroup: freeMaxMembersPerGroup,
            monthlyAiChats: freeMonthlyAiChats,
            monthlyAiScans: freeMonthlyAiScans,
            allowCsvExport: true,
            allowPdfExport: false,
            allowBudgetAlerts: false,
            allowCloudThumbnails: false,
            allowUltraAnomalyDiagnosis: false,
          ),
        PlanTier.pro => const TierLimits(
            maxCloudSyncTransactions: null,
            maxSavingsGoals: proMaxGoals,
            maxRecurringRules: null,
            maxGroups: proMaxGroups,
            maxMembersPerGroup: proMaxMembersPerGroup,
            monthlyAiChats: proMonthlyAiChats,
            monthlyAiScans: proMonthlyAiScans,
            allowCsvExport: true,
            allowPdfExport: true,
            allowBudgetAlerts: true,
            allowCloudThumbnails: true,
            allowUltraAnomalyDiagnosis: false,
          ),
        PlanTier.ultra => const TierLimits(
            maxCloudSyncTransactions: null,
            maxSavingsGoals: null,
            maxRecurringRules: null,
            maxGroups: null,
            maxMembersPerGroup: ultraMaxMembersPerGroup,
            monthlyAiChats: null,
            monthlyAiScans: null,
            allowCsvExport: true,
            allowPdfExport: true,
            allowBudgetAlerts: true,
            allowCloudThumbnails: true,
            allowUltraAnomalyDiagnosis: true,
          ),
      };

  static String _aiChatKey(String uid, String monthKey) =>
      'ai_chat_used_${uid}_$monthKey';

  static String _aiScanKey(String uid, String monthKey) =>
      'ai_scan_used_${uid}_$monthKey';

  String get _currentMonthKey =>
      SpendWiseFormatters.formatMonthKey(_nowProvider());

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  /// Loads current month quotas for [user] and caches the optional BYOK key.
  Future<QuotaSnapshot> loadForUser(UserProfile user) async {
    final monthKey = _currentMonthKey;
    final chats = await _prefsService.getInt(_aiChatKey(user.uid, monthKey));
    final scans = await _prefsService.getInt(_aiScanKey(user.uid, monthKey));
    _customApiKey = await _prefsService.getGeminiApiKey(uid: user.uid);

    final snapshot = QuotaSnapshot(
      uid: user.uid,
      tier: user.planTier,
      limits: limitsFor(user.planTier),
      aiChatsUsed: chats,
      aiScansUsed: scans,
      monthKey: monthKey,
    );
    _snapshot = snapshot;
    _safeNotify();
    return snapshot;
  }

  /// Read-only check verifying [user] has remaining monthly AI chat quota.
  Future<bool> canUseAiChat(UserProfile user) async {
    final limits = limitsFor(user.planTier);
    if (limits.monthlyAiChats == null) return true;
    final used = await _prefsService.getInt(_aiChatKey(user.uid, _currentMonthKey));
    return used < limits.monthlyAiChats!;
  }

  /// Read-only check verifying [user] has remaining monthly AI scan quota.
  Future<bool> canUseAiScan(UserProfile user) async {
    final limits = limitsFor(user.planTier);
    if (limits.monthlyAiScans == null) return true;
    final used = await _prefsService.getInt(_aiScanKey(user.uid, _currentMonthKey));
    return used < limits.monthlyAiScans!;
  }

  /// Consumes one monthly AI chat query for [user]. Returns `false` if the
  /// user's monthly tier quota has already been reached.
  Future<bool> consumeAiChat(UserProfile user) async {
    final monthKey = _currentMonthKey;
    final limits = limitsFor(user.planTier);
    final key = _aiChatKey(user.uid, monthKey);
    final used = await _prefsService.getInt(key);

    if (limits.monthlyAiChats != null && used >= limits.monthlyAiChats!) {
      await loadForUser(user);
      return false;
    }

    final next = used + 1;
    await _prefsService.setInt(key, next);
    await loadForUser(user);
    return true;
  }

  /// Consumes one monthly AI receipt scan for [user]. Returns `false` if the
  /// user's monthly tier quota has already been reached.
  Future<bool> consumeAiScan(UserProfile user) async {
    final monthKey = _currentMonthKey;
    final limits = limitsFor(user.planTier);
    final key = _aiScanKey(user.uid, monthKey);
    final used = await _prefsService.getInt(key);

    if (limits.monthlyAiScans != null && used >= limits.monthlyAiScans!) {
      await loadForUser(user);
      return false;
    }

    final next = used + 1;
    await _prefsService.setInt(key, next);
    await loadForUser(user);
    return true;
  }

  Future<String?> getUserGeminiApiKey({String? uid}) async {
    final effectiveUid = uid ?? _snapshot?.uid;
    final key = await _prefsService.getGeminiApiKey(uid: effectiveUid);
    _customApiKey = key;
    return key;
  }

  Future<void> setUserGeminiApiKey(String? key, {String? uid}) async {
    final effectiveUid = uid ?? _snapshot?.uid;
    final trimmed = key?.trim() ?? '';
    await _prefsService.setGeminiApiKey(
      trimmed.isEmpty ? null : trimmed,
      uid: effectiveUid,
    );
    _customApiKey = trimmed.isEmpty ? null : trimmed;
    _safeNotify();
  }

  void clearSnapshot() {
    _snapshot = null;
    _customApiKey = null;
    _safeNotify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
