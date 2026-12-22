import 'package:flutter/material.dart';

import 'theme/spendwise_theme.dart';

/// Root SpendWise application widget.
///
/// On `main` foundation, renders a clean Fintech bootstrap shell confirming
/// theme, Firebase status, and modular integration readiness for all 6 team
/// branches. Feature branches wire in Auth, Dashboard, History, Add/Edit,
/// Budgets & Goals, Camera, TTS, Cloud Sync, and Pro Paywall via PRs.
class SpendWiseApp extends StatelessWidget {
  final bool firebaseReady;
  final String? firebaseStatusNote;

  const SpendWiseApp({
    super.key,
    required this.firebaseReady,
    this.firebaseStatusNote,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendWise',
      debugShowCheckedModeBanner: false,
      theme: SpendWiseTheme.light(),
      darkTheme: SpendWiseTheme.dark(),
      themeMode: ThemeMode.system,
      home: _FoundationHomeScreen(
        firebaseReady: firebaseReady,
        firebaseStatusNote: firebaseStatusNote,
      ),
    );
  }
}

class _FoundationHomeScreen extends StatelessWidget {
  final bool firebaseReady;
  final String? firebaseStatusNote;

  const _FoundationHomeScreen({
    required this.firebaseReady,
    this.firebaseStatusNote,
  });

  static const List<({String module, String owner, String branch})> _modules = [
    (
      module: 'Foundation, Contracts & CI/CD',
      owner: 'PING WENCHAO (226969)',
      branch: 'main — Ready',
    ),
    (
      module: 'SQLite DB, Auth Lifecycle & Firestore Sync',
      owner: 'SHENG JIAWEI (226994)',
      branch: 'feat/backend-data-sync',
    ),
    (
      module: 'Fintech Design System, Auth & Profile UI',
      owner: 'LI JINZE (226805)',
      branch: 'feat/ui-design-system',
    ),
    (
      module: 'Adaptive Shell, Charts, Quick Add & History',
      owner: 'CHEN SHUAIPENG (228163)',
      branch: 'feat/frontend-core-screens',
    ),
    (
      module: 'Receipt Camera, TTS Summary & Test Suite',
      owner: 'PAN ZIHENG (226922)',
      branch: 'feat/camera-and-tests',
    ),
    (
      module: 'Pro Paywall, Instant Alerts, Export & Goals',
      owner: 'MA LINGXIANG (226885)',
      branch: 'feat/pro-pack-business',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: SpendWiseTheme.heroGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: SpendWiseTheme.softCardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SpendWise',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            Text(
                              'SSW3401 Group 2 • v2 Foundation',
                              style: TextStyle(
                                color: Color(0xFFD1FAE5),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          firebaseReady
                              ? Icons.cloud_done_rounded
                              : Icons.phonelink_lock_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            firebaseReady
                                ? 'Firebase connected (group2-spendwise-app)'
                                : 'Local Offline Preview Mode',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (firebaseStatusNote != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      firebaseStatusNote!,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Team Feature Modules',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            for (final item in _modules) ...[
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(
                      item.branch.contains('Ready')
                          ? Icons.check_circle_rounded
                          : Icons.account_tree_rounded,
                      color: scheme.onPrimaryContainer,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    item.module,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    '${item.owner}\n${item.branch}',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                  isThreeLine: true,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}
