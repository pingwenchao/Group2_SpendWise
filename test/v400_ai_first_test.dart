import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/data/local/prefs_service.dart';
import 'package:spendwise/data/repositories/fake_spendwise_repository.dart';
import 'package:spendwise/l10n/generated/app_localizations.dart';
import 'package:spendwise/models/transaction_item.dart';
import 'package:spendwise/models/user_profile.dart';
import 'package:spendwise/screens/add_transaction_screen.dart';
import 'package:spendwise/screens/ai_assistant_screen.dart';
import 'package:spendwise/screens/budgets_goals_screen.dart';
import 'package:spendwise/screens/dashboard_screen.dart';
import 'package:spendwise/screens/history_screen.dart';
import 'package:spendwise/screens/profile_sync_screen.dart';
import 'package:spendwise/services/ai_advisor_service.dart';
import 'package:spendwise/services/quota_service.dart';
import 'package:spendwise/services/tts_summary_service.dart';
import 'package:spendwise/theme/spendwise_theme.dart';
import 'package:spendwise/viewmodels/finance_viewmodel.dart';
import 'package:spendwise/viewmodels/settings_viewmodel.dart';

Widget _wrap({
  required Widget child,
  String localeCode = 'en',
  FinanceViewModel? financeVm,
  SettingsViewModel? settingsVm,
  QuotaService? quotaService,
}) {
  Widget app = MaterialApp(
    theme: SpendWiseTheme.light(),
    locale: Locale(localeCode),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: child,
  );
  final providers = <ChangeNotifierProvider<dynamic>>[
    if (financeVm != null) ChangeNotifierProvider.value(value: financeVm),
    if (settingsVm != null) ChangeNotifierProvider.value(value: settingsVm),
    if (quotaService != null) ChangeNotifierProvider.value(value: quotaService),
  ];
  if (providers.isNotEmpty) {
    app = MultiProvider(
      providers: [
        if (financeVm != null) ChangeNotifierProvider.value(value: financeVm),
        if (settingsVm != null) ChangeNotifierProvider.value(value: settingsVm),
        if (quotaService != null)
          ChangeNotifierProvider.value(value: quotaService),
        ChangeNotifierProvider(create: (_) => TtsSummaryService()),
      ],
      child: app,
    );
  }
  return app;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('v4.0.1 Fresh Mint 2.0 theme tokens', () {
    test('uses airy Fresh Mint 2.0 emerald palette matched to brand icon', () {
      expect(SpendWiseTheme.brandTeal, const Color(0xFF10B981));
      expect(SpendWiseTheme.deepEmerald, const Color(0xFF059669));
      expect(SpendWiseTheme.brightEmerald, const Color(0xFF34D399));
      expect(SpendWiseTheme.warmGold, const Color(0xFFD97706));
      expect(SpendWiseTheme.lightCanvas, const Color(0xFFF6F8FA));
      expect(
        SpendWiseTheme.light().colorScheme.primary,
        const Color(0xFF10B981),
      );
      expect(
        SpendWiseTheme.dark().colorScheme.primary,
        const Color(0xFF34D399),
      );
    });
  });

  group('v4.0.0 AI Quick-Log parser', () {
    final cats = ['Food', 'Transport', 'Rent', 'Study', 'Allowance', 'Other'];
    final now = DateTime(2026, 12, 29, 12, 0);

    test('parses structured Gemini JSON response when key is configured',
        () async {
      final service = AiAdvisorService(
        defaultApiKey: 'AQ.fake_test_key',
        postHandler: (uri, headers, body) async {
          expect(uri.toString(), contains('gemini-3.5-flash-lite'));
          return (
            statusCode: 200,
            body: jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {
                        'text': jsonEncode({
                          'type': 'expense',
                          'amount': 14.5,
                          'currency': 'MYR',
                          'category': 'Food',
                          'date': '2026-12-28',
                          'note': 'Mamak Nasi Lemak',
                        }),
                      },
                    ],
                  },
                },
              ],
            }),
          );
        },
      );

      final result = await service.parseQuickExpenseText(
        text: '昨晚 Mamak 椰浆饭 14.5',
        categoryNames: cats,
        baseCurrencyCode: 'MYR',
        now: now,
      );

      expect(result.isSuccess, isTrue);
      expect(result.usedCloudAi, isTrue);
      expect(result.type, TransactionType.expense);
      expect(result.amount, 14.5);
      expect(result.currencyCode, 'MYR');
      expect(result.categoryHint, 'Food');
      expect(result.date?.day, 28);
      expect(result.note, 'Mamak Nasi Lemak');
    });

    test('falls back to offline parser on HTTP 500 or missing API key',
        () async {
      final failingService = AiAdvisorService(
        defaultApiKey: 'AQ.fake_test_key',
        postHandler: (_, _, _) async => (statusCode: 500, body: 'error'),
      );

      final resHttp = await failingService.parseQuickExpenseText(
        text: 'Grab to campus 18',
        categoryNames: cats,
        baseCurrencyCode: 'MYR',
        now: now,
      );
      expect(resHttp.isSuccess, isTrue);
      expect(resHttp.usedCloudAi, isFalse);
      expect(resHttp.amount, 18.0);
      expect(resHttp.categoryHint, 'Transport');

      final noKeyService = AiAdvisorService(defaultApiKey: '');
      final resNoKey = await noKeyService.parseQuickExpenseText(
        text: '收到生活费 1000 元',
        categoryNames: cats,
        baseCurrencyCode: 'MYR',
        now: now,
      );
      expect(resNoKey.isSuccess, isTrue);
      expect(resNoKey.usedCloudAi, isFalse);
      expect(resNoKey.type, TransactionType.income);
      expect(resNoKey.amount, 1000.0);
      expect(resNoKey.currencyCode, 'CNY');
      expect(resNoKey.categoryHint, 'Allowance');
    });

    test('offline parser handles yesterday ZH expense & foreign USD', () {
      final zh = AiAdvisorService.parseQuickExpenseOffline(
        text: '昨晚 Mamak 椰浆饭 14.5',
        categoryNames: cats,
        baseCurrencyCode: 'MYR',
        now: now,
      );
      expect(zh.isSuccess, isTrue);
      expect(zh.type, TransactionType.expense);
      expect(zh.amount, 14.5);
      expect(zh.categoryHint, 'Food');
      expect(zh.date?.day, 28);

      final fx = AiAdvisorService.parseQuickExpenseOffline(
        text: 'Starbucks USD 6.50',
        categoryNames: cats,
        baseCurrencyCode: 'MYR',
        now: now,
      );
      expect(fx.isSuccess, isTrue);
      expect(fx.currencyCode, 'USD');
      expect(fx.amount, 6.5);
      expect(fx.categoryHint, 'Food');

      expect(AiAdvisorService.looksLikeQuickLogIntent('记一笔 Grab 18'), isTrue);
      expect(
        AiAdvisorService.looksLikeQuickLogIntent('How much did I spend?'),
        isFalse,
      );
    });
  });

  group('v4.0.0 AddTransactionScreen dual-mode & auto-scan', () {
    testWidgets(
        'sample chip parses, confirms & saves transaction directly, or switches to Manual prefilled',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final financeVm = FinanceViewModel(repository: FakeSpendWiseRepository());
      addTearDown(financeVm.dispose);
      await financeVm.bindUser('u_v4_add');
      final settingsVm = SettingsViewModel();
      addTearDown(settingsVm.dispose);

      await tester.pumpWidget(
        _wrap(
          financeVm: financeVm,
          settingsVm: settingsVm,
          localeCode: 'zh',
          child: AddTransactionScreen(
            initialAiMode: true,
            onParseQuickText: (text, cats) async =>
                AiAdvisorService.parseQuickExpenseOffline(
              text: text,
              categoryNames: [for (final c in cats) c.name],
              baseCurrencyCode: 'MYR',
              now: DateTime(2026, 12, 29),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AI 速记'), findsOneWidget);
      expect(find.text('手动记账'), findsOneWidget);
      expect(
        tester.getSize(find.text('解析')).width,
        greaterThan(0),
      );
      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.text('解析'),
                matching: find.byType(InkWell),
              ).first,
            )
            .width,
        greaterThanOrEqualTo(68.0),
      );

      await tester.tap(find.text('午餐椰浆饭 12.5'));
      await tester.pumpAndSettle();

      expect(find.text('确认入账'), findsOneWidget);
      expect(find.text('微调'), findsOneWidget);

      // Tweak switches to Manual with parsed amount prefilled.
      await tester.tap(find.text('微调'));
      await tester.pumpAndSettle();
      expect(find.text('12.50'), findsOneWidget);

      // Switch back to AI mode and save directly from confirmation card.
      await tester.tap(find.text('AI 速记'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认入账'));
      await tester.pumpAndSettle();

      expect(financeVm.transactions.length, 1);
      expect(financeVm.transactions.first.amount, 12.5);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'autoAiScanOnReceipt invokes onScanReceipt right after photo pick and shows confirm card',
        (tester) async {
      final financeVm = FinanceViewModel(repository: FakeSpendWiseRepository());
      addTearDown(financeVm.dispose);
      await financeVm.bindUser('u_v4_scan');
      final settingsVm = SettingsViewModel();
      addTearDown(settingsVm.dispose);

      int scanCalls = 0;
      await tester.pumpWidget(
        _wrap(
          financeVm: financeVm,
          settingsVm: settingsVm,
          localeCode: 'en',
          child: AddTransactionScreen(
            initialAiMode: true,
            autoAiScanOnReceipt: true,
            onParseQuickText: (text, _) async => null,
            onCaptureReceipt: () async => ReceiptAttachmentData(
              fileName: 'receipt_test.png',
              bytes: Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
            ),
            onScanReceipt: (file, thumb, bytes, cats) async {
              scanCalls++;
              return const ReceiptScanResult(
                amount: 27.80,
                currencyCode: 'MYR',
                merchantNote: 'Cafe UPM',
                suggestedCategoryName: 'Food',
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Snap & Scan'));
      await tester.pumpAndSettle();

      expect(scanCalls, 1);
      expect(find.text('Confirm & Save'), findsOneWidget);
      expect(find.text('Cafe UPM'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('v4.0.0 5-Tab IA & EN/ZH responsive checks (360x780 @ 1.3x)', () {
    for (final lang in ['en', 'zh']) {
      testWidgets(
          'Dashboard, History, Plan & Profile render cleanly ($lang @ 360x780 @ 1.3x)',
          (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final financeVm =
            FinanceViewModel(repository: FakeSpendWiseRepository());
        addTearDown(financeVm.dispose);
        await financeVm.bindUser('u_v4_ia_$lang');
        final settingsVm = SettingsViewModel();
        addTearDown(settingsVm.dispose);

        // 1. Dashboard: 2 top-right buttons + C-position AI Quick Log bar + 2 tool pills.
        String? submittedPrompt;
        await tester.pumpWidget(
          _wrap(
            financeVm: financeVm,
            settingsVm: settingsVm,
            localeCode: lang,
            child: DashboardScreen(
              onOpenAiAssistant: () {},
              onOpenFamilyGroups: () {},
              onAiQuickLogText: (text) => submittedPrompt = text,
              onAiScanReceipt: () {},
              onOpenBillSplitter: () {},
              onOpenRecurringBills: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byIcon(Icons.auto_awesome_rounded),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byIcon(Icons.group_rounded),
          ),
          findsOneWidget,
        );
        await tester.enterText(
          find.byType(TextField).first,
          lang == 'zh' ? '午餐 15' : 'Lunch 15',
        );
        final quickLogBtnLabel = lang == 'zh' ? '速记' : 'Log';
        expect(
          tester
              .getSize(
                find
                    .ancestor(
                      of: find.text(quickLogBtnLabel),
                      matching: find.byType(InkWell),
                    )
                    .first,
              )
              .width,
          greaterThanOrEqualTo(68.0),
        );
        await tester.tap(find.text(quickLogBtnLabel));
        await tester.pumpAndSettle();
        expect(submittedPrompt, lang == 'zh' ? '午餐 15' : 'Lunch 15');

        // 2. History: top-right Export icon button.
        int exportClicks = 0;
        await tester.pumpWidget(
          _wrap(
            financeVm: financeVm,
            settingsVm: settingsVm,
            localeCode: lang,
            child: HistoryScreen(onOpenExport: () => exportClicks++),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byIcon(Icons.ios_share_rounded));
        await tester.pumpAndSettle();
        expect(exportClicks, 1);

        // 3. Plan (BudgetsGoalsScreen): Health Score card + upgraded Recurring card.
        int healthClicks = 0;
        int recurringClicks = 0;
        await tester.pumpWidget(
          _wrap(
            financeVm: financeVm,
            settingsVm: settingsVm,
            localeCode: lang,
            child: BudgetsGoalsScreen(
              onOpenFinancialHealth: () => healthClicks++,
              onOpenRecurringBills: () => recurringClicks++,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(lang == 'zh' ? '规划' : 'Plan'), findsOneWidget);
        final healthTile =
            find.text(lang == 'zh' ? '财务健康与预测' : 'Financial Health');
        await tester.ensureVisible(healthTile);
        await tester.tap(healthTile);
        await tester.pumpAndSettle();
        expect(healthClicks, 1);
        final recTile =
            find.text(lang == 'zh' ? '周期账单与订阅' : 'Recurring Bills');
        await tester.ensureVisible(recTile);
        await tester.tap(recTile);
        await tester.pumpAndSettle();
        expect(recurringClicks, 1);

        // 4. Slimmed Profile: no duplicate AI / Recurring / Export rows.
        const user = UserProfile(
          uid: 'u_v4_prof',
          name: 'Ping',
          email: 'p@upm.edu.my',
          planTier: PlanTier.free,
          updatedAt: 1,
        );
        await tester.pumpWidget(
          _wrap(
            financeVm: financeVm,
            settingsVm: settingsVm,
            localeCode: lang,
            child: ProfileSyncScreen(
              user: user,
              isFirebaseBacked: false,
              isOnline: true,
              formattedLastSynced: 'Never',
              selectedMonthLabel: 'Dec 2026',
              monthEntryCount: 0,
              isDarkMode: false,
              onUpdateName: (_) async {},
              onSendEmailVerification: () async {},
              onReloadVerification: () async {},
              onToggleDarkMode: (_) {},
              onTogglePro: (_) {},
              onToggleSyncThumbnails: (_) {},
              onOpenProUpgrade: () {},
              onOpenFamilyGroups: () {},
              onOpenAiAssistant: () {},
              onOpenRecurringBills: () {},
              onOpenExportReports: () {},
              onManageCategories: () {},
              onSyncNow: () async {},
              onExportPdf: () async {},
              onExportCsv: () async {},
              onSignOut: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text(lang == 'zh' ? '导出报表' : 'Export Reports'),
          findsNothing,
        );
        expect(
          find.text(lang == 'zh' ? '周期账单与订阅' : 'Recurring Bills'),
          findsNothing,
        );
      });
    }

    testWidgets('AiAssistantScreen exposes 1-tap Chat-to-Log action',
        (tester) async {
      final financeVm = FinanceViewModel(repository: FakeSpendWiseRepository());
      addTearDown(financeVm.dispose);
      await financeVm.bindUser('u_v4_chat');
      final settingsVm = SettingsViewModel();
      addTearDown(settingsVm.dispose);
      final quotaService = QuotaService(prefsService: PrefsService());
      addTearDown(quotaService.dispose);

      const user = UserProfile(
        uid: 'u_v4_chat',
        name: 'Ping',
        email: 'p@upm.edu.my',
        planTier: PlanTier.ultra,
        updatedAt: 1,
      );
      QuickExpenseParseResult? logged;

      await tester.pumpWidget(
        _wrap(
          financeVm: financeVm,
          settingsVm: settingsVm,
          quotaService: quotaService,
          localeCode: 'zh',
          child: AiAssistantScreen(
            user: user,
            aiService: AiAdvisorService(defaultApiKey: ''),
            onOpenPlans: () {},
            onQuickLogExpense: (parsed) async {
              logged = parsed;
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '记一笔 Grab 去学院 18');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      final quickLogBtn = find.textContaining('一键入账');
      expect(quickLogBtn, findsOneWidget);
      await tester.tap(quickLogBtn);
      await tester.pumpAndSettle();

      expect(logged?.amount, 18.0);
      expect(logged?.categoryHint, 'Transport');
      expect(find.text('已记入账本'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
