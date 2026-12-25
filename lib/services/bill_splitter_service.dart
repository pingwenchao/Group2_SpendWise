import '../utils/formatters.dart';

/// Splitting mode supported by the Makan Bill Splitter.
enum SplitMode { equal, custom }

/// Single diner participating in a split bill.
class BillParticipant {
  final String id;
  final String name;
  final double customSubtotal;

  const BillParticipant({
    required this.id,
    required this.name,
    this.customSubtotal = 0.0,
  });

  BillParticipant copyWith({
    String? name,
    double? customSubtotal,
  }) {
    return BillParticipant(
      id: id,
      name: name ?? this.name,
      customSubtotal: customSubtotal ?? this.customSubtotal,
    );
  }
}

/// Calculated share owed by one diner including applicable charges/taxes.
class SplitPersonResult {
  final String id;
  final String name;
  final double subtotal;
  final double serviceCharge;
  final double sst;
  final double total;

  const SplitPersonResult({
    required this.id,
    required this.name,
    required this.subtotal,
    required this.serviceCharge,
    required this.sst,
    required this.total,
  });
}

/// Full bill calculation with guaranteed sen-level reconciliation.
class BillSplitCalculation {
  final double subtotal;
  final double serviceCharge;
  final double sst;
  final double grandTotal;
  final List<SplitPersonResult> shares;

  const BillSplitCalculation({
    required this.subtotal,
    required this.serviceCharge,
    required this.sst,
    required this.grandTotal,
    required this.shares,
  });
}

/// Pure integer-sen Malaysian Makan Bill Splitter supporting optional
/// 10% Service Charge and 6% SST in both Equal and Custom split modes.
class BillSplitterService {
  const BillSplitterService._();

  static BillSplitCalculation calculate({
    required SplitMode mode,
    required double equalSubtotal,
    required List<BillParticipant> participants,
    required bool includeServiceCharge10,
    required bool includeSst6,
  }) {
    if (participants.isEmpty) {
      return const BillSplitCalculation(
        subtotal: 0,
        serviceCharge: 0,
        sst: 0,
        grandTotal: 0,
        shares: [],
      );
    }

    if (mode == SplitMode.equal) {
      final safeSub =
          (equalSubtotal.isFinite && equalSubtotal > 0) ? equalSubtotal : 0.0;
      final subSen = (safeSub * 100).round();
      final scSen = includeServiceCharge10 ? (subSen * 10 / 100).round() : 0;
      final sstSen = includeSst6 ? (subSen * 6 / 100).round() : 0;
      final grandSen = subSen + scSen + sstSen;

      final count = participants.length;
      final baseSub = subSen ~/ count;
      final remSub = subSen % count;
      final baseSc = scSen ~/ count;
      final remSc = scSen % count;
      final baseSst = sstSen ~/ count;
      final remSst = sstSen % count;
      final baseGrand = grandSen ~/ count;
      final remGrand = grandSen % count;

      final shares = <SplitPersonResult>[];
      for (int i = 0; i < count; i++) {
        final p = participants[i];
        shares.add(
          SplitPersonResult(
            id: p.id,
            name: p.name,
            subtotal: (baseSub + (i < remSub ? 1 : 0)) / 100.0,
            serviceCharge: (baseSc + (i < remSc ? 1 : 0)) / 100.0,
            sst: (baseSst + (i < remSst ? 1 : 0)) / 100.0,
            total: (baseGrand + (i < remGrand ? 1 : 0)) / 100.0,
          ),
        );
      }

      return BillSplitCalculation(
        subtotal: subSen / 100.0,
        serviceCharge: scSen / 100.0,
        sst: sstSen / 100.0,
        grandTotal: grandSen / 100.0,
        shares: shares,
      );
    }

    // Custom mode: compute each diner's subtotal, 10% SC, 6% SST in sen so
    // overall totals reconcile identically with the sum of all shares.
    int totalSubSen = 0;
    int totalScSen = 0;
    int totalSstSen = 0;
    int totalGrandSen = 0;
    final shares = <SplitPersonResult>[];

    for (final p in participants) {
      final safe = (p.customSubtotal.isFinite && p.customSubtotal > 0)
          ? p.customSubtotal
          : 0.0;
      final pSubSen = (safe * 100).round();
      final pScSen = includeServiceCharge10 ? (pSubSen * 10 / 100).round() : 0;
      final pSstSen = includeSst6 ? (pSubSen * 6 / 100).round() : 0;
      final pGrandSen = pSubSen + pScSen + pSstSen;

      totalSubSen += pSubSen;
      totalScSen += pScSen;
      totalSstSen += pSstSen;
      totalGrandSen += pGrandSen;

      shares.add(
        SplitPersonResult(
          id: p.id,
          name: p.name,
          subtotal: pSubSen / 100.0,
          serviceCharge: pScSen / 100.0,
          sst: pSstSen / 100.0,
          total: pGrandSen / 100.0,
        ),
      );
    }

    return BillSplitCalculation(
      subtotal: totalSubSen / 100.0,
      serviceCharge: totalScSen / 100.0,
      sst: totalSstSen / 100.0,
      grandTotal: totalGrandSen / 100.0,
      shares: shares,
    );
  }

  /// Generates clean EN/ZH itemized summary text suitable for WhatsApp/Telegram.
  static String formatShareSummary({
    required BillSplitCalculation calc,
    required String title,
    required String currencyCode,
    required String languageCode,
    required bool includeServiceCharge10,
    required bool includeSst6,
  }) {
    final isZh = languageCode.toLowerCase().startsWith('zh');
    String fmt(double v) =>
        SpendWiseFormatters.formatMoney(v, currencyCode: currencyCode);
    final heading = title.trim().isNotEmpty
        ? title.trim()
        : (isZh ? '聚餐 AA 账单' : 'Makan Bill Split');

    final lines = <String>[
      heading,
      '${isZh ? '小计' : 'Subtotal'}: ${fmt(calc.subtotal)}',
    ];
    if (includeServiceCharge10) {
      lines.add('${isZh ? '服务费 10%' : 'Service Charge (10%)'}: ${fmt(calc.serviceCharge)}');
    }
    if (includeSst6) {
      lines.add('SST (6%): ${fmt(calc.sst)}');
    }
    lines.add('${isZh ? '总计' : 'Grand Total'}: ${fmt(calc.grandTotal)}');
    lines.add('');
    for (final s in calc.shares) {
      lines.add('• ${s.name}: ${fmt(s.total)}');
    }
    return lines.join('\n');
  }
}
