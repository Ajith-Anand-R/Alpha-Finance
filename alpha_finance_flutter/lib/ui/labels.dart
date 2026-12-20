import 'package:flutter/widgets.dart';

enum FinanceLabel {
  home('Home', 'முகப்பு'),
  ledger('Transactions', 'பரிவர்த்தனைகள்'),
  add('Import', 'இறக்குமதி'),
  analytics('Analytics', 'பகுப்பாய்வு'),
  family('Family', 'குடும்பம்'),
  income('Income', 'வருமானம்'),
  expenses('Expenses', 'செலவுகள்'),
  savings('Savings', 'சேமிப்பு'),
  cash('Cash in Hand', 'கையிருப்புப் பணம்'),
  appearance('Appearance', 'தோற்றம்'),
  language('Language', 'மொழி'),
  light('Light', 'ஒளிரும்'),
  dark('Dark', 'இருண்ட'),
  amoled('AMOLED black', 'AMOLED கருப்பு'),
  thisMonth('This month', 'இந்த மாதம்'),
  resetPeriod('Reset period', 'காலத்தை மீட்டமை'),
  settings('Settings', 'அமைப்புகள்');

  const FinanceLabel(this.english, this.tamil);
  final String english;
  final String tamil;

  String of(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ta' ? tamil : english;
}
