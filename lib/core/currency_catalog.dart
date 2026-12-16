class CurrencyInfo {
  final String code;
  final String name;
  final String countryCode; // Изменено название для ясности

  const CurrencyInfo(this.code, this.name, this.countryCode);
}

class CurrencyCatalog {
  static const List<CurrencyInfo> all = [
    CurrencyInfo('RUB', 'Russian Ruble', 'ru'),
    CurrencyInfo('VND', 'Viet Nam Dong', 'vn'),
    CurrencyInfo('HKD', 'Hong Kong Dollar', 'hk'),
    CurrencyInfo('USD', 'Dollar', 'us'),
    CurrencyInfo('NTS', 'Taiwan Dollar', 'tw'),
    CurrencyInfo('JS',  'Jamaica Dollar', 'jm'),
    CurrencyInfo('KRM', 'Korean Won', 'kr'),
    CurrencyInfo('EUR', 'Euro', 'eu'),
  ];

  static CurrencyInfo byCode(String code) =>
      all.firstWhere((c) => c.code == code,
          orElse: () => CurrencyInfo(code, code, 'us'));
}