/// Configuration and built-in offline reference rates for supported currencies.
///
/// Rates are expressed as "how many units of this currency equal 1 MYR".
class CurrencyConfig {
  final String code;
  final String symbol;
  final bool spaceAfterSymbol;
  final int decimals;
  final String nameEn;
  final String nameZh;
  final String spokenEn;
  final String spokenZh;
  final List<int> quickChips;
  final double fallbackRateFromMyr;

  const CurrencyConfig({
    required this.code,
    required this.symbol,
    required this.spaceAfterSymbol,
    required this.decimals,
    required this.nameEn,
    required this.nameZh,
    required this.spokenEn,
    required this.spokenZh,
    required this.quickChips,
    required this.fallbackRateFromMyr,
  });

  String get prefix => spaceAfterSymbol ? '$symbol ' : symbol;

  String localizedName(String languageCode) =>
      languageCode.toLowerCase().startsWith('zh') ? nameZh : nameEn;

  String spokenUnit(String languageCode) =>
      languageCode.toLowerCase().startsWith('zh') ? spokenZh : spokenEn;
}

class CurrencyCatalog {
  CurrencyCatalog._();

  static const String defaultCode = 'MYR';

  static const List<CurrencyConfig> supported = [
    CurrencyConfig(
      code: 'MYR',
      symbol: 'RM',
      spaceAfterSymbol: true,
      decimals: 2,
      nameEn: 'Malaysian Ringgit',
      nameZh: '马来西亚林吉特',
      spokenEn: 'ringgit',
      spokenZh: '令吉',
      quickChips: [5, 10, 20, 50],
      fallbackRateFromMyr: 1.0,
    ),
    CurrencyConfig(
      code: 'CNY',
      symbol: '¥',
      spaceAfterSymbol: false,
      decimals: 2,
      nameEn: 'Chinese Yuan',
      nameZh: '人民币',
      spokenEn: 'yuan',
      spokenZh: '元',
      quickChips: [10, 20, 50, 100],
      fallbackRateFromMyr: 1.63,
    ),
    CurrencyConfig(
      code: 'USD',
      symbol: r'$',
      spaceAfterSymbol: false,
      decimals: 2,
      nameEn: 'US Dollar',
      nameZh: '美元',
      spokenEn: 'dollars',
      spokenZh: '美元',
      quickChips: [5, 10, 20, 50],
      fallbackRateFromMyr: 0.225,
    ),
    CurrencyConfig(
      code: 'SGD',
      symbol: r'S$',
      spaceAfterSymbol: false,
      decimals: 2,
      nameEn: 'Singapore Dollar',
      nameZh: '新加坡元',
      spokenEn: 'Singapore dollars',
      spokenZh: '新币',
      quickChips: [5, 10, 20, 50],
      fallbackRateFromMyr: 0.30,
    ),
    CurrencyConfig(
      code: 'GBP',
      symbol: '£',
      spaceAfterSymbol: false,
      decimals: 2,
      nameEn: 'British Pound',
      nameZh: '英镑',
      spokenEn: 'pounds',
      spokenZh: '英镑',
      quickChips: [5, 10, 20, 50],
      fallbackRateFromMyr: 0.175,
    ),
    CurrencyConfig(
      code: 'EUR',
      symbol: '€',
      spaceAfterSymbol: false,
      decimals: 2,
      nameEn: 'Euro',
      nameZh: '欧元',
      spokenEn: 'euros',
      spokenZh: '欧元',
      quickChips: [5, 10, 20, 50],
      fallbackRateFromMyr: 0.21,
    ),
    CurrencyConfig(
      code: 'JPY',
      symbol: '¥',
      spaceAfterSymbol: false,
      decimals: 0,
      nameEn: 'Japanese Yen',
      nameZh: '日元',
      spokenEn: 'yen',
      spokenZh: '日元',
      quickChips: [500, 1000, 2000, 5000],
      fallbackRateFromMyr: 34.5,
    ),
    CurrencyConfig(
      code: 'AUD',
      symbol: r'A$',
      spaceAfterSymbol: false,
      decimals: 2,
      nameEn: 'Australian Dollar',
      nameZh: '澳元',
      spokenEn: 'Australian dollars',
      spokenZh: '澳元',
      quickChips: [5, 10, 20, 50],
      fallbackRateFromMyr: 0.35,
    ),
  ];

  static final Map<String, CurrencyConfig> _byCode = {
    for (final c in supported) c.code: c,
  };

  static String normalizeCode(String? raw) {
    final upper = raw?.trim().toUpperCase() ?? '';
    return _byCode.containsKey(upper) ? upper : defaultCode;
  }

  static CurrencyConfig byCode(String? code) =>
      _byCode[normalizeCode(code)] ?? supported.first;
}
