enum AccountGroup { asset, liability, income, expense, equity }

enum AccountType {
  bankSavings(AccountGroup.asset, 'Savings Bank'),
  bankCurrent(AccountGroup.asset, 'Current Bank'),
  cashInHand(AccountGroup.asset, 'Cash in Hand'),
  upiWallet(AccountGroup.asset, 'UPI / Wallet'),
  investment(AccountGroup.asset, 'Investment'),
  fixedDeposit(AccountGroup.asset, 'Fixed Deposit'),
  epfPpf(AccountGroup.asset, 'EPF / PPF'),
  goldSilver(AccountGroup.asset, 'Gold / Silver'),
  receivable(AccountGroup.asset, 'Money Lent'),
  otherAsset(AccountGroup.asset, 'Other Asset'),
  creditCard(AccountGroup.liability, 'Credit Card'),
  loan(AccountGroup.liability, 'Loan / EMI'),
  payable(AccountGroup.liability, 'Money Borrowed'),
  incomeCategory(AccountGroup.income, 'Income'),
  expenseCategory(AccountGroup.expense, 'Expense'),
  openingEquity(AccountGroup.equity, 'Opening Equity');

  final AccountGroup group;
  final String displayName;
  const AccountType(this.group, this.displayName);

  static AccountType fromName(String raw) =>
      AccountType.values.firstWhere((e) => e.name == raw, orElse: () => AccountType.otherAsset);
}

enum TransactionKind {
  expense('Expense'),
  income('Income'),
  transfer('Internal Transfer'),
  cashWithdrawal('ATM Withdrawal'),
  cashDeposit('Cash Deposit'),
  creditCardPayment('Card Bill Payment'),
  refund('Refund'),
  reversal('Reversal'),
  openingBalance('Opening Balance'),
  cashAdjustment('Cash Reconciliation'),
  loanGiven('Money Lent'),
  borrowed('Money Borrowed');

  final String displayName;
  const TransactionKind(this.displayName);

  static TransactionKind fromName(String raw) =>
      TransactionKind.values.firstWhere((e) => e.name == raw, orElse: () => TransactionKind.expense);
}

enum PaymentMethod {
  upi('UPI'),
  cash('Cash'),
  creditCard('Credit Card'),
  debitCard('Debit Card'),
  netBanking('Net Banking'),
  neft('NEFT'),
  imps('IMPS'),
  autoDebit('Auto Debit'),
  wallet('Wallet'),
  other('Other');

  final String displayName;
  const PaymentMethod(this.displayName);

  static PaymentMethod fromName(String raw) =>
      PaymentMethod.values.firstWhere((e) => e.name == raw, orElse: () => PaymentMethod.upi);
}

enum WorkspaceRole {
  owner('Owner', true, true, true, true),
  admin('Admin', true, true, true, true),
  editor('Editor', true, true, false, true),
  viewer('Viewer', false, false, false, false);

  final String displayName;
  final bool canEdit;
  final bool canManageBudgets;
  final bool canManageMembers;
  final bool canExport;
  const WorkspaceRole(this.displayName, this.canEdit, this.canManageBudgets, this.canManageMembers, this.canExport);

  static WorkspaceRole fromName(String raw) =>
      WorkspaceRole.values.firstWhere((e) => e.name.toLowerCase() == raw.toLowerCase(), orElse: () => WorkspaceRole.viewer);
}

enum ImportSource {
  manual('Manual'),
  csv('Bank CSV'),
  excel('Excel Statement'),
  pdf('PDF Statement'),
  gpay('Google Pay'),
  phonepe('PhonePe'),
  paytm('Paytm'),
  amazonPay('Amazon Pay'),
  bhim('BHIM UPI'),
  billPhoto('Bill / Receipt'),
  smsText('SMS / Text');

  final String displayName;
  const ImportSource(this.displayName);
}

enum InvestmentType {
  gold('Gold'),
  silver('Silver'),
  stock('Stocks'),
  etf('ETF'),
  mutualFund('Mutual Funds'),
  fixedDeposit('Fixed Deposit'),
  epf('EPF'),
  ppf('PPF'),
  nps('NPS'),
  realEstate('Real Estate'),
  other('Other Asset');

  final String displayName;
  const InvestmentType(this.displayName);

  static InvestmentType fromName(String raw) =>
      InvestmentType.values.firstWhere((e) => e.name == raw, orElse: () => InvestmentType.other);
}

enum BillCategory {
  subscription('Subscription'),
  rent('Rent'),
  electricity('Electricity'),
  waterGas('Water / Gas'),
  internetMobile('Internet / Mobile'),
  emi('EMI'),
  loan('Loan'),
  insurance('Insurance'),
  creditCardDue('Credit Card Due'),
  moneyLent('Money Lent'),
  moneyBorrowed('Money Borrowed'),
  other('Other');

  final String displayName;
  const BillCategory(this.displayName);

  static BillCategory fromName(String raw) =>
      BillCategory.values.firstWhere((e) => e.name == raw, orElse: () => BillCategory.other);
}

enum RecurrenceFrequency {
  daily('Daily', 1),
  weekly('Weekly', 7),
  monthly('Monthly', 30),
  quarterly('Quarterly', 91),
  annual('Annual', 365);

  final String displayName;
  final int days;
  const RecurrenceFrequency(this.displayName, this.days);

  static RecurrenceFrequency fromName(String raw) =>
      RecurrenceFrequency.values.firstWhere((e) => e.name == raw, orElse: () => RecurrenceFrequency.monthly);
}

class StandardCategories {
  static const expense = [
    'Groceries',
    'Food & Dining',
    'Fuel & Transport',
    'Rent & Housing',
    'Utilities & Bills',
    'Healthcare',
    'Shopping',
    'Entertainment',
    'Education',
    'Travel',
    'Insurance',
    'Subscriptions',
    'Personal Care',
    'Family & Kids',
    'EMI & Interest',
    'Taxes & Fees',
    'Gifts & Charity',
    'Miscellaneous',
  ];

  static const income = [
    'Salary',
    'Business Income',
    'Freelance',
    'Interest',
    'Dividends',
    'Rental Income',
    'Cashback & Rewards',
    'Refund',
    'Gift Received',
    'Other Income',
  ];
}

class IndianFinancialYear {
  final int startYear;
  final int startMonth;

  const IndianFinancialYear(this.startYear, {this.startMonth = 4});

  int get endYear => startYear + 1;
  String get label => 'FY $startYear-${(endYear % 100).toString().padLeft(2, '0')}';

  DateTime get startDate => DateTime(startYear, startMonth, 1);
  DateTime get endDate => DateTime(startYear + 1, startMonth, 1).subtract(const Duration(days: 1));

  static IndianFinancialYear forDate(DateTime date, {int startMonth = 4}) {
    final year = date.month >= startMonth ? date.year : date.year - 1;
    return IndianFinancialYear(year, startMonth: startMonth);
  }

  static IndianFinancialYear current({int startMonth = 4}) =>
      forDate(DateTime.now(), startMonth: startMonth);

  static (DateTime, DateTime) monthRange(DateTime ref) => (
        DateTime(ref.year, ref.month, 1),
        DateTime(ref.year, ref.month + 1, 0, 23, 59, 59, 999),
      );
}
