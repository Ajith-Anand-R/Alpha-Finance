import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../core/domain.dart';
import '../core/double_entry_engine.dart';
import '../core/money.dart';
import '../core/sensitive_data_guard.dart';
import '../core/untrusted_document_sanitizer.dart';
import '../domain/models/bill_models.dart';
import '../data/repositories/bill_breakdown_repository.dart';

class CategoryPrediction {
  final String category;
  final double confidence;
  const CategoryPrediction(this.category, this.confidence);
}

class AiCategorizer {
  static const Set<String> essentialCategories = {
    'Groceries',
    'Rent & Housing',
    'Utilities & Bills',
    'Healthcare',
    'Education',
    'Insurance',
    'EMI & Interest',
    'Taxes & Fees',
    'Fuel & Transport',
  };

  static bool isEssential(String category) => essentialCategories.contains(category);

  static const _expenseRules = <String, List<String>>{
    'Groceries': [
      'blinkit', 'zepto', 'instamart', 'bigbasket', 'dmart', 'reliance smart', 'kirana', 'grocery',
      'groceries', 'saravana', 'pothys', 'nilgiris', 'spar', 'fruits', 'rice', 'dal', 'atta', 'sugar', 'eggs',
      'vegetables', 'vegetable', 'milk', 'amul', 'aavin', 'supermarket', 'ration',
      'किराना', 'सब्जी', 'दूध', 'மளிகை', 'காய்கறி', 'பால்',
    ],
    'Food & Dining': [
      'swiggy', 'zomato', 'dominos', 'mcdonald', 'kfc', 'starbucks', 'cafe', 'restaurant', 'biryani',
      'food', 'bakery', 'lunch', 'dinner', 'breakfast', 'coffee', 'tea', 'chai', 'snack', 'snacks',
      'samosa', 'idli', 'dosa', 'tiffin', 'juice', 'pizza', 'burger', 'shawarma', 'parotta', 'sandwich', 'canteen', 'meals',
      'भोजन', 'உணவு', 'தேநீர்', 'சிற்றுண்டி',
    ],
    'Fuel & Transport': [
      'uber', 'ola', 'rapido', 'namma yatri', 'indianoil', 'bpcl', 'hpcl', 'petrol', 'diesel', 'fuel', 'fastag',
      'metro', 'toll', 'redbus', 'auto', 'cab', 'bus', 'train', 'parking', 'bike',
      'पेट्रोल', 'பெட்ரோல்', 'டீசல்',
    ],
    'Rent & Housing': [
      'rent', 'nobroker', 'mygate', 'society', 'maintenance', 'landlord', 'urban company', 'furniture', 'ikea',
      'किराया', 'வாடகை',
    ],
    'Utilities & Bills': [
      'bescom', 'msedcl', 'tata power', 'tangedco', 'tneb', 'electricity', 'water bill', 'gas', 'indane',
      'jio', 'airtel', 'broadband', 'wifi', 'recharge', 'bbps', 'power bill',
      'बिजली', 'மின்சாரம்', 'தண்ணீர்',
    ],
    'Healthcare': [
      'apollo', '1mg', 'pharmeasy', 'practo', 'hospital', 'clinic', 'pharmacy', 'medical', 'medicine', 'lenskart',
      'दवाई', 'மருந்து', 'மருத்துவமனை',
    ],
    'Shopping': ['amazon', 'flipkart', 'myntra', 'ajio', 'nykaa', 'meesho', 'croma', 'reliance digital', 'decathlon', 'zudio', 'mall'],
    'Entertainment': ['bookmyshow', 'pvr', 'inox', 'movie', 'cinema', 'concert', 'gaming'],
    'Subscriptions': ['netflix', 'prime video', 'hotstar', 'spotify', 'youtube premium', 'icloud', 'google one', 'chatgpt', 'subscription'],
    'Travel': ['irctc', 'makemytrip', 'goibibo', 'indigo', 'air india', 'flight', 'hotel', 'oyo', 'airbnb'],
    'Education': ['school', 'college', 'tuition', 'coaching', 'fees', 'udemy', 'coursera', 'books', 'கல்வி'],
    'Insurance': ['lic', 'hdfc life', 'icici prudential', 'star health', 'acko', 'policybazaar', 'insurance', 'premium'],
    'Personal Care': ['salon', 'barber', 'spa', 'cult.fit', 'gym', 'cosmetics', 'laundry'],
    'Family & Kids': ['baby', 'diaper', 'toys', 'daycare', 'allowance', 'parents'],
    'EMI & Interest': ['emi', 'loan repayment', 'home loan', 'car loan', 'bajaj finserv', 'nach', 'late fee'],
    'Taxes & Fees': ['income tax', 'gst', 'tds', 'challan', 'property tax', 'bank charge', 'annual fee'],
    'Gifts & Charity': ['gift', 'donation', 'charity', 'temple', 'diwali', 'wedding'],
  };

  static const _incomeRules = <String, List<String>>{
    'Salary': ['salary', 'payroll', 'stipend', 'sal cr', 'bonus', 'சம்பளம்', 'वेतन'],
    'Business Income': ['invoice', 'settlement', 'razorpay', 'payout'],
    'Freelance': ['freelance', 'consulting', 'retainer'],
    'Interest': ['interest', 'int.pd', 'fd int', 'sbint'],
    'Dividends': ['dividend', 'div cr'],
    'Cashback & Rewards': ['cashback', 'reward'],
    'Refund': ['refund', 'reversal', 'chargeback'],
  };

  static String normalizeKey(String raw) => raw
      .toLowerCase()
      .replaceAll(RegExp(r'\b(upi|paytm|gpay|phonepe|bhim|okaxis|okicici|okhdfcbank|ybl|ibl|pvt|ltd|india)\b'), ' ')
      .replaceAll(RegExp(r'[^a-z0-9\u0900-\u097F\u0B80-\u0BFF ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static CategoryPrediction categorize(String raw, {bool isIncome = false, Map<String, String> learned = const {}}) {
    final lower = raw.toLowerCase();
    final key = normalizeKey(raw);
    if (learned.containsKey(key)) return CategoryPrediction(learned[key]!, 0.98);
    for (final e in learned.entries) {
      if (e.key.length >= 3 && lower.contains(e.key)) return CategoryPrediction(e.value, 0.92);
    }
    final rules = isIncome ? _incomeRules : _expenseRules;
    String? best;
    var bestScore = 0;
    for (final entry in rules.entries) {
      var score = 0;
      for (final kw in entry.value) {
        final matched = kw.length <= 4 && RegExp(r'^[a-z0-9]+$').hasMatch(kw)
            ? RegExp('\\b${RegExp.escape(kw)}\\b').hasMatch(lower)
            : lower.contains(kw);
        if (matched) {
          score += kw.length >= 5 ? 3 : 2;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = entry.key;
      }
    }
    if (best != null) return CategoryPrediction(best, (0.72 + min(bestScore, 5) * 0.045).clamp(0.7, 0.96));
    return CategoryPrediction(isIncome ? 'Other Income' : 'Miscellaneous', 0.35);
  }

  static TransactionKind detectKind(String raw, bool isCredit) {
    final l = raw.toLowerCase();
    if (['atm', 'cwdr', 'cash wdl', 'cash withdrawal', 'nfs/'].any(l.contains)) return TransactionKind.cashWithdrawal;
    if (['credit card bill', 'cc bill', 'cred club', 'card payment'].any(l.contains)) return TransactionKind.creditCardPayment;
    if (['cash deposit', 'cdm'].any(l.contains)) return TransactionKind.cashDeposit;
    if (['self transfer', 'own account', 'internal transfer'].any(l.contains)) return TransactionKind.transfer;
    if (isCredit && (l.contains('refund') || l.contains('reversal'))) return TransactionKind.refund;
    return isCredit ? TransactionKind.income : TransactionKind.expense;
  }
}

class AiInsightItem {
  final String title;
  final String detail;
  final String severity; // POSITIVE | INFO | WARNING | CRITICAL
  final Money? potentialSavings;
  const AiInsightItem(this.title, this.detail, this.severity, {this.potentialSavings});
}

class ForecastPoint {
  final int days;
  final Money projectedBalance;
  final Money projectedNet;
  const ForecastPoint(this.days, this.projectedBalance, this.projectedNet);
}

class SubscriptionPriceHike {
  final String merchant;
  final Money previousAmount;
  final Money newAmount;
  final double percentIncrease;
  const SubscriptionPriceHike(this.merchant, this.previousAmount, this.newAmount, this.percentIncrease);
}

class PeriodSummarySnapshot {
  final String label;
  final Money income;
  final Money expense;
  final Money savings;
  const PeriodSummarySnapshot(this.label, this.income, this.expense, this.savings);
}

class FinancialHealthScore {
  final int score;
  final String grade;
  final Map<String, int> breakdown;
  const FinancialHealthScore(this.score, this.grade, this.breakdown);
}

class AiIntelligenceReport {
  final List<AiInsightItem> insights;
  final List<String> recurringAlerts;
  final List<SubscriptionPriceHike> priceHikes;
  final List<String> duplicatePaymentAlerts;
  final List<String> budgetShortageAlerts;
  final List<ForecastPoint> forecasts;
  final List<String> anomalies;
  final Money essentialSpend;
  final Money discretionarySpend;
  final double incomeStabilityScore; // 0..100 (higher = steadier)
  final List<PeriodSummarySnapshot> periodSummaries; // Daily, Weekly, Monthly, Annual FY
  final FinancialHealthScore healthScore;

  const AiIntelligenceReport({
    required this.insights,
    required this.recurringAlerts,
    required this.priceHikes,
    required this.duplicatePaymentAlerts,
    required this.budgetShortageAlerts,
    required this.forecasts,
    required this.anomalies,
    required this.essentialSpend,
    required this.discretionarySpend,
    required this.incomeStabilityScore,
    required this.periodSummaries,
    required this.healthScore,
  });
}

class AiIntelligenceService {
  static final Map<String, String> _explanationCache = {};

  static const _categoryAliases = <String, String>{
    'grocery': 'Groceries',
    'dining': 'Food & Dining',
    'food': 'Food & Dining',
    'electricity': 'Utilities & Bills',
    'eating out': 'Food & Dining',
    'transport': 'Fuel & Transport',
    'fuel': 'Fuel & Transport',
    'rent': 'Rent & Housing',
    'utilities': 'Utilities & Bills',
    'medical': 'Healthcare',
    'subscription': 'Subscriptions',
  };

  static bool _mentions(String query, String phrase) =>
      query.contains(' $phrase ');

  static Future<String?> _explainWithGemini(String question, String key) async {
    final cached = _explanationCache[question];
    if (cached != null) return cached;
    try {
      final response = await http.post(
        Uri.https(
          'generativelanguage.googleapis.com',
          '/v1beta/models/gemini-2.5-flash-lite:generateContent',
        ),
        headers: {'Content-Type': 'application/json', 'x-goog-api-key': key},
        body: jsonEncode({
          'systemInstruction': {
            'parts': [
              {'text': 'Briefly explain general personal-finance concepts. You have no access to the user ledger. Do not infer personal figures or give individualized recommendations.'},
            ],
          },
          'contents': [
            {'parts': [{'text': question}]},
          ],
          'generationConfig': {
            'maxOutputTokens': 192,
            'thinkingConfig': {'thinkingBudget': 0},
          },
        }),
      ).timeout(const Duration(seconds: 4));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List<dynamic>?;
      final parts = candidates?.firstOrNull?['content']?['parts'] as List<dynamic>?;
      final answer = parts?.map((part) => part['text'] as String? ?? '').join().trim();
      if (answer == null || answer.isEmpty) return null;
      if (_explanationCache.length >= 24) {
        _explanationCache.remove(_explanationCache.keys.first);
      }
      return _explanationCache[question] = '$answer\n\n(Gemini • General explanation)';
    } catch (_) {
      return null;
    }
  }

  static AiIntelligenceReport analyze({
    required List<LedgerAccountModel> accounts,
    required List<JournalEntryModel> entries,
    Map<String, Money> monthlyBudgetLimits = const {},
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;
    final (mStart, _) = IndianFinancialYear.monthRange(now);
    final posted = entries.where((entry) => !entry.isDeleted && entry.timestampMillis <= nowMs).toList();
    final summary = DoubleEntryEngine.summarize(
      accounts: accounts,
      entries: posted,
      periodStartMillis: mStart.millisecondsSinceEpoch,
      periodEndMillis: nowMs,
    );
    final accountById = {for (final account in accounts) account.id: account};
    final activeExpenses = posted.where((entry) => entry.kind == TransactionKind.expense &&
        entry.importSource != 'summary_only' &&
        entry.merchant != 'Private Item').toList();
    final activeIncomes = posted.where((entry) => entry.kind == TransactionKind.income).toList();
    final todayStart = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final weekStart = DateTime(now.year, now.month, now.day - 6).millisecondsSinceEpoch;
    final mStartMs = mStart.millisecondsSinceEpoch;
    final fy = IndianFinancialYear.forDate(now);
    final fyStartMs = fy.startDate.millisecondsSinceEpoch;
    final windowStartMs = DateTime(now.year, now.month, now.day - 89).millisecondsSinceEpoch;

    var essPaise = 0, discPaise = 0;
    var dInc = 0, dExp = 0, wInc = 0, wExp = 0, yInc = 0, yExp = 0;
    var recentExpSum = 0, recentIncSum = 0;
    int? minExpTs, minIncTs;
    final incByMonth = <String, int>{};
    for (final entry in posted) {
      final ts = entry.timestampMillis;
      var income = 0, expense = 0;
      for (final line in entry.lines) {
        final account = accountById[line.accountId];
        if (account?.group == AccountGroup.income) {
          income += line.credit.paise - line.debit.paise;
        } else if (account?.group == AccountGroup.expense) {
          final net = line.debit.paise - line.credit.paise;
          expense += net;
          if (ts >= mStartMs) {
            final category = line.category.isEmpty ? account!.name : line.category;
            if (AiCategorizer.isEssential(category)) {
              essPaise += net;
            } else {
              discPaise += net;
            }
          }
        }
      }
      if (income != 0) {
        final date = DateTime.fromMillisecondsSinceEpoch(ts);
        final key = '${date.year}-${date.month}';
        incByMonth.update(key, (total) => total + income, ifAbsent: () => income);
      }
      if (ts >= fyStartMs) {
        yInc += income;
        yExp += expense;
      }
      if (ts >= weekStart) {
        wInc += income;
        wExp += expense;
      }
      if (ts >= todayStart) {
        dInc += income;
        dExp += expense;
      }
      if (ts >= windowStartMs) {
        if (income != 0) {
          recentIncSum += income;
          minIncTs = min(minIncTs ?? ts, ts);
        }
        if (expense != 0) {
          recentExpSum += expense;
          minExpTs = min(minExpTs ?? ts, ts);
        }
      }
    }
    final moInc = summary.periodIncome.paise;
    final moExp = summary.periodExpense.paise;
    final periodSummaries = [
      PeriodSummarySnapshot('Today', Money(dInc), Money(dExp), Money(dInc - dExp)),
      PeriodSummarySnapshot('Last 7d', Money(wInc), Money(wExp), Money(wInc - wExp)),
      PeriodSummarySnapshot('This Month', Money(moInc), Money(moExp), Money(moInc - moExp)),
      PeriodSummarySnapshot(fy.label, Money(yInc), Money(yExp), Money(yInc - yExp)),
    ];

    var stability = 50.0;
    if (incByMonth.length >= 2) {
      final vals = incByMonth.values.map((v) => v.toDouble()).toList();
      final mean = vals.reduce((a, b) => a + b) / vals.length;
      final std = sqrt(vals.map((v) => pow(v - mean, 2)).reduce((a, b) => a + b) / vals.length);
      final cv = mean > 0 ? (std / mean) * 100.0 : 100.0;
      stability = (100.0 - cv).clamp(0.0, 100.0);
    } else if (incByMonth.length == 1) {
      stability = 80.0;
    }

    final insights = <AiInsightItem>[];
    if (summary.periodIncome.isPositive) {
      final sr = summary.savingsRatePercent;
      if (sr >= 30) {
        insights.add(AiInsightItem('Strong ${sr.toInt()}% Savings Rate', 'Saved ${summary.netSavings.formatIndian()} this month, based on posted ledger entries.', 'POSITIVE'));
      } else if (sr >= 0 && sr < 20) {
        insights.add(AiInsightItem('Savings Rate Below 20%', 'Currently ${sr.toInt()}%. Trimming discretionary spend (${Money(discPaise).formatIndian()}) could save ~${Money((discPaise * 0.25).round()).formatIndian()}/month.', 'WARNING', potentialSavings: Money((discPaise * 0.25).round())));
      } else if (sr < 0) {
        insights.add(AiInsightItem('Deficit Warning', 'Expenses exceed income by ${(-summary.netSavings).formatIndian()} this month.', 'CRITICAL'));
      }
    }

    // O(n) leave-one-out anomaly detection per category (zero inner-loop allocations)
    final anomalies = <String>[];
    final byCat = <String, List<JournalEntryModel>>{};
    final catSumPaise = <String, int>{};
    for (final e in activeExpenses) {
      final cat = e.primaryCategory;
      byCat.putIfAbsent(cat, () => []).add(e);
      catSumPaise[cat] = (catSumPaise[cat] ?? 0) + e.amount.paise;
    }
    byCat.forEach((cat, list) {
      final count = list.length;
      if (count < 3) return;
      final totalPaise = catSumPaise[cat] ?? 0;
      for (final e in list) {
        final amt = e.amount.paise;
        if (amt < 50000) continue;
        final mean = (totalPaise - amt) / (count - 1);
        if (mean > 0 && amt > mean * 2.5) {
          final ratio = (amt / mean).toStringAsFixed(1);
          anomalies.add('${e.merchant.isNotEmpty ? e.merchant : e.title}: ${e.amount.formatIndian()} (${ratio}x usual $cat)');
        }
      }
    });

    // Recurring expenses + Subscription Price Increase detection (memoized merchant normalization)
    final recurring = <String>[];
    final priceHikes = <SubscriptionPriceHike>[];
    final normCache = <String, String>{};
    final normKeyById = <String, String>{};
    final byMerch = <String, List<JournalEntryModel>>{};
    for (final e in activeExpenses) {
      final rawMerch = e.merchant.isNotEmpty ? e.merchant : e.title;
      final k = normCache.putIfAbsent(rawMerch, () => AiCategorizer.normalizeKey(rawMerch));
      normKeyById[e.id] = k;
      if (k.length >= 2) byMerch.putIfAbsent(k, () => []).add(e);
    }
    byMerch.forEach((k, list) {
      if (list.length < 2) return;
      list.sort((a, b) => a.timestampMillis.compareTo(b.timestampMillis));
      final avgDays = (list.last.timestampMillis - list.first.timestampMillis) / ((list.length - 1) * 86400000);
      if (avgDays >= 25 && avgDays <= 35) {
        final avgAmt = Money((list.map((e) => e.amount.paise).reduce((a, b) => a + b) / list.length).round());
        recurring.add('${list.last.merchant}: ~${avgAmt.formatIndian()}/month');
        final prev = list[list.length - 2].amount;
        final latest = list.last.amount;
        if (prev.isPositive && latest.paise > (prev.paise * 1.05).round()) {
          final pct = ((latest.paise - prev.paise) / prev.paise) * 100.0;
          priceHikes.add(SubscriptionPriceHike(list.last.merchant, prev, latest, pct));
        }
      }
    });

    // Compare only adjacent payments with the same merchant and amount.
    final duplicateAlerts = <String>[];
    final sortedExp = [...activeExpenses]..sort((a, b) => a.timestampMillis.compareTo(b.timestampMillis));
    final previousPayment = <(String, int), JournalEntryModel>{};
    for (final entry in sortedExp) {
      final merchant = normKeyById[entry.id];
      if (merchant == null || merchant.isEmpty) continue;
      final key = (merchant, entry.amount.paise);
      final previous = previousPayment[key];
      if (previous != null &&
          entry.timestampMillis - previous.timestampMillis <= 2 * 86400000) {
        final label = previous.merchant.isNotEmpty ? previous.merchant : previous.title;
        duplicateAlerts.add('Possible double charge: $label ${entry.amount.formatIndian()}');
      }
      previousPayment[key] = entry;
    }

    // Budget shortage forecaster (projects end-of-month burn vs budget limit)
    final budgetShortages = <String>[];
    final dayOfMonth = now.day.clamp(1, 31);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    monthlyBudgetLimits.forEach((cat, limit) {
      if (!limit.isPositive) return;
      final spent = summary.expenseByCategory[cat] ?? Money.zero;
      final projected = (spent.paise / dayOfMonth) * daysInMonth;
      if (projected > limit.paise) {
        final over = Money((projected - limit.paise).round());
        budgetShortages.add('$cat projected to exceed budget by ${over.formatIndian()}');
      }
    });

    // Multi-month cash-flow forecast (single-pass trailing 90d window, zero list allocations)
    final liquid = summary.cashInHand + summary.bankAndUpi;
    final expSpanDays = ((nowMs - (minExpTs ?? nowMs)) / 86400000.0).clamp(30.0, 90.0);
    final incSpanDays = ((nowMs - (minIncTs ?? nowMs)) / 86400000.0).clamp(30.0, 90.0);
    final dailyExp = recentExpSum / expSpanDays;
    final dailyInc = recentIncSum / incSpanDays;
    final dailyNet = dailyInc - dailyExp;
    final forecasts = [30, 60, 90].map((d) {
      final net = Money((dailyNet * d).round());
      return ForecastPoint(d, liquid + net, net);
    }).toList();

    // Explainable 0–100 Financial Health Score
    final monthlyBurn = dailyExp * 30.0;
    final savingsPts = summary.periodIncome.isPositive
        ? (summary.savingsRatePercent >= 30 ? 30 : (summary.savingsRatePercent >= 20 ? 24 : (summary.savingsRatePercent >= 10 ? 16 : (summary.savingsRatePercent > 0 ? 8 : 0))))
        : 10;
    final runwayMonths = monthlyBurn > 0 ? liquid.paise / monthlyBurn : (liquid.isPositive ? 6.0 : 0.0);
    final runwayPts = runwayMonths >= 6 ? 25 : (runwayMonths >= 3 ? 17 : (runwayMonths >= 1 ? 10 : 3));
    final totalCcLimit = accounts.where((a) => a.type == AccountType.creditCard).fold<int>(0, (s, a) => s + a.creditLimit.paise);
    final ccUtil = totalCcLimit > 0 ? (summary.creditCardDue.paise / totalCcLimit) * 100.0 : 0.0;
    final creditPts = ccUtil <= 10 ? 20 : (ccUtil <= 30 ? 16 : (ccUtil <= 50 ? 10 : 4));
    final anomalyPts = anomalies.isEmpty ? 15 : (anomalies.length == 1 ? 10 : 5);
    final trackingPts = (activeExpenses.isNotEmpty && activeIncomes.isNotEmpty) ? 10 : (entries.isNotEmpty ? 5 : 0);
    final totalScore = posted.isEmpty ? 0 : (savingsPts + runwayPts + creditPts + anomalyPts + trackingPts).clamp(0, 100);
    final grade = posted.isEmpty ? 'Insufficient data' : totalScore >= 80 ? 'Excellent' : (totalScore >= 65 ? 'Good' : (totalScore >= 45 ? 'Fair' : 'Needs Attention'));

    if (priceHikes.isNotEmpty) {
      final h = priceHikes.first;
      insights.add(AiInsightItem('Price Hike: ${h.merchant}', 'Increased ${h.percentIncrease.toStringAsFixed(0)}% (${h.previousAmount.formatIndian()} → ${h.newAmount.formatIndian()}).', 'WARNING'));
    }
    if (duplicateAlerts.isNotEmpty) {
      insights.add(AiInsightItem('Possible Duplicate Payment', duplicateAlerts.first, 'WARNING'));
    }
    if (budgetShortages.isNotEmpty) {
      insights.add(AiInsightItem('Budget Shortage Forecast', budgetShortages.first, 'WARNING'));
    }
    if (anomalies.isNotEmpty) {
      insights.add(AiInsightItem('Unusual Transaction Flagged', anomalies.first, 'WARNING'));
    }

    return AiIntelligenceReport(
      insights: insights,
      recurringAlerts: recurring,
      priceHikes: priceHikes,
      duplicatePaymentAlerts: duplicateAlerts,
      budgetShortageAlerts: budgetShortages,
      forecasts: forecasts,
      anomalies: anomalies,
      essentialSpend: Money(essPaise),
      discretionarySpend: Money(discPaise),
      incomeStabilityScore: stability,
      periodSummaries: periodSummaries,
      healthScore: FinancialHealthScore(totalScore, grade, {
        'Savings Rate': savingsPts,
        'Emergency Runway': runwayPts,
        'Credit Health': creditPts,
        'Spend Stability': anomalyPts,
        'Ledger Discipline': trackingPts,
      }),
    );
  }

  /// Ledger questions use only the caller's authorized, on-device snapshot.
  static Future<String> askAssistant({
    required String query,
    required String workspaceName,
    required List<LedgerAccountModel> accounts,
    required List<JournalEntryModel> entries,
    required FinancialSummary summary,
    required AiIntelligenceReport report,
    required Map<String, String> memberNames,
    required Money investmentTotal,
    List<({String name, DateTime due, Money amount})> unpaidBills = const [],
    List<JournalEntryModel>? visibleTransactions,
    Map<String, BillBreakdown> receiptBreakdowns = const {},
    List<({String category, String period, Money limit, Money spent})> budgets = const [],
    List<({String name, Money saved, Money target})> goals = const [],
    String? geminiApiKey,
    bool cloudAiConsent = false,
    DateTime? referenceDate,
  }) async {
    final sanitized = UntrustedDocumentSanitizer.sanitize(query, maxLength: 600);
    final safeQuery = SensitiveDataGuard.redact(sanitized.sanitizedText).trim();
    final q = ' ${AiCategorizer.normalizeKey(safeQuery)} ';
    final now = referenceDate ?? DateTime.now();
    bool mentions(String phrase) => _mentions(q, phrase);

    if (safeQuery.toLowerCase().startsWith('ask gemini:')) {
      final key = geminiApiKey?.trim();
      if (!cloudAiConsent || key == null || key.isEmpty) {
        return 'Enable Gemini in Security settings and add an API key to request a general explanation.';
      }
      final question = safeQuery.substring('ask gemini:'.length).trim();
      if (question.isEmpty || sanitized.hadInjectionAttempt) {
        return 'Enter a general finance question after “Ask Gemini:”.';
      }
      return await _explainWithGemini(question, key) ??
          'Gemini is unavailable. Try a ledger question such as “How much did I spend last month?”';
    }

    FinancialSummary summarize(DateTime start, DateTime end) =>
        DoubleEntryEngine.summarize(
          accounts: accounts,
          entries: entries,
          periodStartMillis: start.millisecondsSinceEpoch,
          periodEndMillis: end.millisecondsSinceEpoch,
        );

    final liquid = summary.cashInHand + summary.bankAndUpi;
    // Receipt item & price lookup (unit-safe, strictly from visible entries).
    if (receiptBreakdowns.isNotEmpty &&
        (mentions('price') || mentions('bought') || mentions('buy') || mentions('item') ||
            mentions('receipt') || mentions('saravana') || mentions('dmart') || mentions('last time'))) {
      final stop = {'what', 'did', 'i', 'we', 'my', 'our', 'the', 'was', 'is', 'of', 'at', 'from', 'in', 'last', 'time', 'price', 'cost', 'how', 'much', 'bought', 'buy', 'show', 'list', 'find', 'receipt', 'bill', 'item', 'items', 'history', 'compare'};
      final terms = AiCategorizer.normalizeKey(safeQuery)
          .split(' ')
          .where((w) => w.length >= 2 && !stop.contains(w))
          .toList();
      if (terms.isNotEmpty) {
        final visible = (visibleTransactions ?? entries)
            .where((e) => !e.isDeleted && e.importSource != 'summary_only' && e.merchant != 'Private Item' && receiptBreakdowns.containsKey(e.id))
            .toList()
          ..sort((a, b) => b.timestampMillis.compareTo(a.timestampMillis));
        final hits = <String>[];
        for (final entry in visible) {
          final bill = BillBreakdownRepository.hydrateWithEntry(receiptBreakdowns[entry.id]!, entry);
          final merchantMatch = terms.any((t) => bill.merchant.toLowerCase().contains(t));
          final dt = DateTime.fromMillisecondsSinceEpoch(entry.timestampMillis);
          for (final item in bill.items) {
            final itemMatch = terms.any((t) => item.name.toLowerCase().contains(t));
            if (itemMatch || merchantMatch) {
              final unit = item.unit.trim().isEmpty ? 'unit' : item.unit.trim();
              final up = item.unitPrice ?? (item.quantity > 0 ? Money((item.amount.paise / item.quantity).round()) : item.amount);
              final qty = item.quantity == item.quantity.roundToDouble() ? item.quantity.round().toString() : item.quantity.toString();
              hits.add('• ${dt.day}/${dt.month}/${dt.year} ${bill.merchant} — ${item.name} ($qty $unit): ${up.formatIndian(showDecimals: true)}/$unit (line ${item.amount.formatIndian(showDecimals: true)})');
              if (hits.length >= 10) break;
            }
          }
          if (hits.length >= 10) break;
        }
        if (hits.isNotEmpty) {
          return 'Receipt item matches (units kept separate):\n${hits.join('\n')}';
        }
      }
    }
    // Live budget status query.
    if (mentions('budget') && !mentions('shortage')) {
      if (budgets.isEmpty) {
        return 'No budgets set yet in $workspaceName. Type “set grocery budget 8000” to create one.';
      }
      final lines = budgets.map((b) {
        final left = b.limit - b.spent;
        final pct = b.limit.isPositive ? ((b.spent.paise * 100) / b.limit.paise).round() : 0;
        final status = left.isNegative ? 'OVER by ${left.abs().formatIndian()}' : '${left.formatIndian()} left';
        return '• ${b.category} (${b.period}): ${b.spent.formatIndian()} / ${b.limit.formatIndian()} ($pct%) — $status';
      }).join('\n');
      return 'Budgets ($workspaceName):\n$lines';
    }
    // Live savings goals query.
    if (mentions('goal') || mentions('goals')) {
      if (goals.isEmpty) {
        return 'No savings goals yet. Type “add goal laptop 60000” to create one.';
      }
      final lines = goals.map((g) {
        final pct = g.target.isPositive ? ((g.saved.paise * 100) / g.target.paise).round() : 0;
        return '• ${g.name}: ${g.saved.formatIndian()} / ${g.target.formatIndian()} ($pct%)';
      }).join('\n');
      return 'Savings Goals ($workspaceName):\n$lines';
    }
    // Unpaid / upcoming bills query.
    if ((mentions('bill') || mentions('bills')) && !mentions('salary') && !mentions('electricity') && !mentions('power bill')) {
      if (unpaidBills.isEmpty) {
        return 'No unpaid bills right now. Type “remind electricity bill 1500” to add one.';
      }
      final sorted = [...unpaidBills]..sort((a, b) => a.due.compareTo(b.due));
      final total = sorted.fold(Money.zero, (t, b) => t + b.amount);
      final lines = sorted.take(10).map((b) => '• ${b.name}: ${b.amount.formatIndian()} (due ${b.due.day}/${b.due.month}/${b.due.year})').join('\n');
      return 'Unpaid Bills (${sorted.length}, total ${total.formatIndian()}):\n$lines';
    }
    // Recent transactions query.
    if (mentions('recent') || mentions('last 5') || mentions('last 10') || mentions('latest transactions')) {
      final list = (visibleTransactions ?? entries)
          .where((e) => !e.isDeleted && e.importSource != 'summary_only')
          .toList()
        ..sort((a, b) => b.timestampMillis.compareTo(a.timestampMillis));
      if (list.isEmpty) return 'No visible transactions yet in $workspaceName.';
      final lines = list.take(8).map((e) {
        final d = DateTime.fromMillisecondsSinceEpoch(e.timestampMillis);
        final name = e.merchant.isEmpty ? e.title : e.merchant;
        return '• ${d.day}/${d.month} $name (${e.primaryCategory}): ${e.amount.formatIndian()}';
      }).join('\n');
      return 'Recent Transactions:\n$lines';
    }
    if (mentions('afford') && mentions('next month')) {
      final amountText = RegExp(r'(?:₹|rs\.?|inr)\s*([0-9,]+(?:\.\d{1,2})?)',
        caseSensitive: false).firstMatch(safeQuery)?.group(1);
      final purchase = Money.parseOrNull(amountText);
      if (purchase == null || !purchase.isPositive) {
        return 'Include the purchase amount in rupees, for example “Can we afford ₹25,000 next month?”';
      }
      final cutoff = DateTime(now.year, now.month + 2);
      final reserved = unpaidBills.where((bill) => bill.due.isBefore(cutoff))
          .fold(Money.zero, (total, bill) => total + bill.amount);
      final after = liquid - reserved - purchase;
      return 'Recorded cash scenario through next month\n'
          '• Cash and bank/UPI balance: ${liquid.formatIndian()}\n'
          '• Listed unpaid bills through next month: ${reserved.formatIndian()}\n'
          '• Proposed purchase: ${purchase.formatIndian()}\n'
          '• ${after.isNegative ? 'Shortfall' : 'Cash remaining'}: ${after.abs().formatIndian()}\n'
          'This assumes no future income or unlisted spending.';
    }
    if (mentions('salary') && (mentions('bills') || mentions('obligations'))) {
      final incomeAccounts = {
        for (final account in accounts)
          if (account.group == AccountGroup.income) account.id: account.name,
      };
      final monthStart = DateTime(now.year, now.month).millisecondsSinceEpoch;
      final salary = Money(entries.where((entry) => !entry.isDeleted &&
          entry.timestampMillis >= monthStart && entry.timestampMillis <= now.millisecondsSinceEpoch)
          .expand((entry) => entry.lines)
          .where((line) => incomeAccounts.containsKey(line.accountId) &&
              (line.category.isEmpty ? incomeAccounts[line.accountId]! : line.category).toLowerCase() == 'salary')
          .fold<int>(0, (total, line) => total + line.credit.paise - line.debit.paise));
      final nextMonth = DateTime(now.year, now.month + 1);
      final bills = unpaidBills.where((bill) => bill.due.isBefore(nextMonth)).toList()
        ..sort((a, b) => a.due.compareTo(b.due));
      final due = bills.fold(Money.zero, (total, bill) => total + bill.amount);
      final listing = bills.take(5).map((bill) => '• ${bill.name}: ${bill.amount.formatIndian()}').join('\n');
      return 'Salary recorded this month: ${salary.formatIndian()}\n'
          'Unpaid bills due by month end, including overdue bills: ${due.formatIndian()}\n'
          'Salary less those bills: ${(salary - due).formatIndian(showSign: true)}'
          '${listing.isEmpty ? '' : '\n$listing'}\nOther spending is outside this calculation.';
    }
    final fy = IndianFinancialYear.forDate(now);
    if ((mentions('show') || mentions('list')) &&
        (mentions('electricity') || mentions('power bill'))) {
      final periodStart = mentions('this year') || mentions('financial year')
          ? fy.startDate : DateTime(now.year, now.month);
      final electricity = RegExp(r'\b(electricity|power bill|bescom|msedcl|tangedco|tneb|tata power)\b',
          caseSensitive: false);
      final matches = (visibleTransactions ?? entries).where((entry) =>
          !entry.isDeleted && entry.kind == TransactionKind.expense &&
          entry.importSource != 'summary_only' && entry.merchant != 'Private Item' &&
          entry.timestampMillis >= periodStart.millisecondsSinceEpoch &&
          entry.timestampMillis <= now.millisecondsSinceEpoch &&
          electricity.hasMatch('${entry.merchant} ${entry.title}')).toList()
        ..sort((a, b) => b.timestampMillis.compareTo(a.timestampMillis));
      if (matches.isEmpty) return 'No visible electricity payments matched the selected period.';
      final lines = matches.take(12).map((entry) {
        final date = DateTime.fromMillisecondsSinceEpoch(entry.timestampMillis);
        final name = entry.merchant.isEmpty ? entry.title : entry.merchant;
        return '• ${date.day}/${date.month}/${date.year} $name: ${entry.amount.formatIndian()}';
      }).join('\n');
      return 'Electricity payments (${matches.length} matched)\n$lines'
          '${matches.length > 12 ? '\nShowing the 12 most recent matches.' : ''}';
    }
    final pastMonth = mentions('last month') || mentions('previous month');
    final asksWhy = mentions('why') || mentions('what changed');
    final asksExpense = ['expenses', 'expense', 'spending', 'spend', 'spent'].any(mentions);
    if (mentions('highest balance') || mentions('largest bank balance')) {
      final balances = DoubleEntryEngine.computeAccountBalances(
        accounts, entries.where((entry) => entry.timestampMillis <= now.millisecondsSinceEpoch).toList(),
      );
      final banks = accounts.where((account) => account.type == AccountType.bankSavings ||
          account.type == AccountType.bankCurrent).toList()
        ..sort((a, b) => balances[b.id]!.compareTo(balances[a.id]!));
      if (banks.isEmpty) return 'There are no visible bank accounts in $workspaceName.';
      final highest = balances[banks.first.id]!;
      final leaders = banks.where((bank) => balances[bank.id] == highest).map((bank) => bank.name);
      return 'Highest recorded bank balance in $workspaceName: ${leaders.join(', ')} '
          '(${highest.formatIndian()}). Based on ledger balances, including unreconciled entries.';
    }
    if (mentions('savings') && mentions('last year')) {
      final priorYear = IndianFinancialYear(fy.startYear - 1, startMonth: fy.startMonth);
      final priorYearEnd = DateTime(fy.startDate.year, fy.startDate.month)
          .subtract(const Duration(milliseconds: 1));
      final previous = summarize(priorYear.startDate, priorYearEnd);
      final current = summarize(fy.startDate, now);
      return 'Net savings (income minus net expenses)\n'
          '• ${fy.label} to date: ${current.netSavings.formatIndian()}\n'
          '• ${priorYear.label}, full year: ${previous.netSavings.formatIndian()}\n'
          '• Difference: ${(current.netSavings - previous.netSavings).formatIndian(showSign: true)}';
    }
    if (pastMonth && asksWhy && asksExpense) {
      final start = DateTime(now.year, now.month - 1);
      final comparableDay = min(now.day, DateTime(now.year, now.month, 0).day);
      final end = DateTime(start.year, start.month, comparableDay,
          now.hour, now.minute, now.second, now.millisecond);
      final previous = summarize(start, end);
      final current = summarize(DateTime(now.year, now.month), now);
      final categoryDeltas = <(String, Money)>[
        for (final category in {...current.expenseByCategory.keys, ...previous.expenseByCategory.keys})
          (category, (current.expenseByCategory[category] ?? Money.zero) -
              (previous.expenseByCategory[category] ?? Money.zero)),
      ]..removeWhere((item) => item.$2 == Money.zero)
       ..sort((a, b) => b.$2.paise.abs().compareTo(a.$2.paise.abs()));
      final details = categoryDeltas.take(5).map(
        (item) => '• ${item.$1}: ${item.$2.formatIndian(showSign: true)}',
      ).join('\n');
      return 'Expense change, month to date vs the same point last month: '
          '${(current.periodExpense - previous.periodExpense).formatIndian(showSign: true)}.\n'
          'Current: ${current.periodExpense.formatIndian()} • Previous: ${previous.periodExpense.formatIndian()}'
          '${details.isEmpty ? '' : '\nLargest category movements:\n$details'}';
    }
    if ((mentions('who') && asksExpense) || mentions('each member') || mentions('by member')) {
      final categories = <String>{
        ...AiCategorizer._expenseRules.keys,
        ...summary.expenseByCategory.keys,
      }.where((category) => mentions(AiCategorizer.normalizeKey(category))).toSet();
      final start = pastMonth ? DateTime(now.year, now.month - 1) :
          mentions('this year') || mentions('financial year') ? fy.startDate : DateTime(now.year, now.month);
      final end = pastMonth ? DateTime(now.year, now.month).subtract(const Duration(milliseconds: 1)) : now;
      final expenseAccounts = {for (final account in accounts)
        if (account.group == AccountGroup.expense) account.id: account.name};
      final byMember = <String, int>{};
      for (final entry in entries) {
        if (entry.isDeleted || entry.importSource == 'summary_only' ||
            entry.timestampMillis < start.millisecondsSinceEpoch ||
            entry.timestampMillis > end.millisecondsSinceEpoch) {
          continue;
        }
        for (final line in entry.lines) {
          final accountName = expenseAccounts[line.accountId];
          if (accountName == null) continue;
          final category = line.category.isEmpty ? accountName : line.category;
          if (categories.isNotEmpty && !categories.contains(category)) continue;
          final name = memberNames[line.memberId ?? entry.memberId] ?? 'Unassigned';
          byMember.update(name, (total) => total + line.debit.paise - line.credit.paise,
              ifAbsent: () => line.debit.paise - line.credit.paise);
        }
      }
      final ranked = byMember.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      if (ranked.isEmpty) return 'No visible member expenses match that request.';
      final label = categories.isEmpty ? 'Expenses' : categories.join(', ');
      final lines = ranked.map((item) => '• ${item.key}: ${Money(item.value).formatIndian()}').join('\n');
      return '$label by member (visible ledger entries, net of refunds)\n$lines';
    }

    final lastMonth = mentions('last month') || mentions('previous month');
    final today = mentions('today');
    final yesterday = mentions('yesterday');
    final lastWeek = mentions('last week');
    final lastSixMonths = mentions('last six months') || mentions('last 6 months');
    final lastSevenDays = mentions('last 7 days') || mentions('last seven days');
    final financialYear = mentions('this year') || mentions('financial year') || mentions('fy');
    final hasPeriod = lastMonth || today || yesterday || lastWeek || lastSevenDays || lastSixMonths || financialYear;
    final compare = mentions('compare') || mentions('versus') || mentions('vs');
    final spending = ['spend', 'spent', 'spending', 'expense', 'expenses',
      'paid', 'cost', 'total', 'how much'].any(mentions);
    final income = ['income', 'earned', 'earn', 'earnings', 'received'].any(mentions);
    final savings = mentions('save') || mentions('saved') || mentions('savings');
    final topCategories = mentions('top categories') || mentions('biggest expenses');
    final categoryMatches = <String>{
      for (final category in [...AiCategorizer._expenseRules.keys, ...summary.expenseByCategory.keys])
        if (mentions(AiCategorizer.normalizeKey(category))) category,
      for (final alias in _categoryAliases.entries)
        if (mentions(alias.key)) alias.value,
    };
    if ((spending || hasPeriod || compare || topCategories || income || savings) &&
        !(mentions('essential') || mentions('discretionary') || mentions('next month') ||
          mentions('forecast') || mentions('net worth') || mentions('cash balance') ||
          mentions('who') || mentions('duplicate') || mentions('price hike') ||
          mentions('cash in hand') || mentions('bank balance') || mentions('liquid cash') ||
          mentions('waste') || mentions('reduce') || mentions('unnecessary') ||
          mentions('by member') || mentions('health score'))) {
      var label = 'This Month';
      var period = summary;
      if (lastMonth) {
        final (start, end) = IndianFinancialYear.monthRange(DateTime(now.year, now.month - 1));
        period = summarize(start, end);
        label = 'Last Month';
      } else if (financialYear) {
        final fy = IndianFinancialYear.forDate(now);
        period = summarize(fy.startDate, now);
        label = fy.label;
      } else if (lastSixMonths) {
        period = summarize(DateTime(now.year, now.month - 6, 1),
            DateTime(now.year, now.month).subtract(const Duration(milliseconds: 1)));
        label = 'Last 6 Complete Months';
      } else if (today || yesterday || lastWeek || lastSevenDays) {
        final weekStart = DateTime(now.year, now.month, now.day - now.weekday + 1);
        final (start, end, name) = switch ((today, yesterday, lastWeek)) {
          (true, _, _) => (DateTime(now.year, now.month, now.day), now, 'Today'),
          (_, true, _) => (DateTime(now.year, now.month, now.day - 1),
              DateTime(now.year, now.month, now.day).subtract(const Duration(milliseconds: 1)), 'Yesterday'),
          (_, _, true) => (DateTime(weekStart.year, weekStart.month, weekStart.day - 7),
              weekStart.subtract(const Duration(milliseconds: 1)), 'Last Week'),
          _ => (DateTime(now.year, now.month, now.day - 6), now, 'Last 7 Days'),
        };
        period = summarize(start, end);
        label = name;
      }

      for (final category in period.expenseByCategory.keys) {
        if (mentions(AiCategorizer.normalizeKey(category))) categoryMatches.add(category);
      }
      if (lastMonth && compare) {
        final metric = income ? 'Income' : savings ? 'Savings' : 'Expense';
        Money value(FinancialSummary snapshot) {
          if (income) return snapshot.periodIncome;
          if (savings) return snapshot.netSavings;
          return categoryMatches.isEmpty ? snapshot.periodExpense : _categoryTotal(snapshot, categoryMatches);
        }
        final current = value(summary);
        final previous = value(period);
        final change = current - previous;
        final percent = previous.isPositive
            ? ' (${(change.paise * 100 / previous.paise).toStringAsFixed(1)}%)'
            : '';
        final categories = categoryMatches.isEmpty ? '' : ' for ${categoryMatches.join(', ')}';
        return '$metric Comparison$categories ($workspaceName):\n'
            '• This Month: ${current.formatIndian()}\n'
            '• Last Month: ${previous.formatIndian()}\n'
            '• Change: ${change.formatIndian(showSign: true)}$percent';
      }
      if (categoryMatches.isNotEmpty && !income && !savings) {
        return categoryMatches.map((category) {
          final amount = period.expenseByCategory[category] ?? Money.zero;
          return '$category ($label): ${amount.formatIndian()}';
        }).join('\n');
      }
      if (spending && !income && !savings && !topCategories) {
        final merchants = period.expenseByMerchant.entries.where((item) {
          final name = AiCategorizer.normalizeKey(item.key);
          return name.length >= 3 &&
              name != 'private item' && name != 'shared summary item' &&
              (mentions('at $name') || mentions('on $name') || mentions('to $name'));
        }).toList();
        if (merchants.isNotEmpty) {
          return merchants.map((item) =>
              '${item.key} ($label): ${item.value.formatIndian()}').join('\n');
        }
        if (RegExp(r'\b(?:spend|spent|spending|paid|expenses) (?:on|at|to)\b').hasMatch(q)) {
          return 'No matching merchant or spending category for $label. Try the name shown in your ledger.';
        }
      }
      if (topCategories) {
        final ranked = period.expenseByCategory.entries.take(5)
            .map((item) => '• ${item.key}: ${item.value.formatIndian()}').join('\n');
        return ranked.isEmpty ? 'No spending categories for $label.' : 'Top Categories ($label):\n$ranked';
      }
      if (income && !savings) return 'Income ($label): ${period.periodIncome.formatIndian()}';
      if (savings && !income) return 'Net Savings ($label): ${period.netSavings.formatIndian()}';
      if (spending && !income && (hasPeriod || mentions('total spending') || mentions('total expenses') ||
          mentions('spend') || mentions('spent') || mentions('expenses'))) {
        return 'Total Expenses ($label): ${period.periodExpense.formatIndian()}';
      }
      if (hasPeriod || income || savings) {
        return '$label Summary ($workspaceName):\nIncome: ${period.periodIncome.formatIndian()}\n'
            'Expenses: ${period.periodExpense.formatIndian()}\nNet Savings: ${period.netSavings.formatIndian()}';
      }
    }

    if (q.contains('essential') || q.contains('discretionary')) {
      final total = report.essentialSpend + report.discretionarySpend;
      final essPct = total.isPositive ? report.essentialSpend.percentageOf(total).round() : 0;
      return 'Essential vs Discretionary (This Month):\n'
          '• Essential (Rent/Groceries/Bills/Health/EMI): ${report.essentialSpend.formatIndian()} ($essPct%)\n'
          '• Discretionary (Dining/Shopping/Subs/Travel): ${report.discretionarySpend.formatIndian()} (${100 - essPct}%)';
    }

    if (q.contains('price hike') || q.contains('duplicate') || q.contains('subscription')) {
      final lines = <String>[
        if (report.priceHikes.isNotEmpty) ...report.priceHikes.map((h) => '• Hike: ${h.merchant} ${h.previousAmount.formatIndian()} → ${h.newAmount.formatIndian()} (+${h.percentIncrease.round()}%)'),
        if (report.duplicatePaymentAlerts.isNotEmpty) ...report.duplicatePaymentAlerts.map((d) => '• $d'),
        if (report.recurringAlerts.isNotEmpty) ...report.recurringAlerts.take(4).map((r) => '• Recurring: $r'),
      ];
      return lines.isEmpty ? 'No subscription hikes or duplicate charges detected!' : 'Alerts:\n${lines.join('\n')}';
    }

    if (mentions('cash') || mentions('bank balance')) {
      return 'Cash in Hand: ${summary.cashInHand.formatIndian()}\nBank & UPI Balance: ${summary.bankAndUpi.formatIndian()}\nTotal Liquid: ${(summary.cashInHand + summary.bankAndUpi).formatIndian()}\n\nTip: You can type "Spent ₹150 on vegetables using cash today" to log quickly!';
    }
    if (q.contains('net worth')) {
      return 'Net Worth ($workspaceName): ${summary.netWorth.formatIndian()}\nAssets: ${summary.totalAssets.formatIndian()}\nLiabilities: ${summary.totalLiabilities.formatIndian()}\nInvestments: ${investmentTotal.formatIndian()}\nHealth Score: ${report.healthScore.score}/100 (${report.healthScore.grade})';
    }
    if (q.contains('wast') || q.contains('reduce') || q.contains('leak') || q.contains('unnecessary')) {
      final topDisc = summary.expenseByCategory.entries.where((e) => !AiCategorizer.isEssential(e.key)).take(4).map((e) => '• ${e.key}: ${e.value.formatIndian()}').join('\n');
      final shortages = report.budgetShortageAlerts.isNotEmpty ? '\n\nBudget Shortages:\n• ${report.budgetShortageAlerts.join('\n• ')}' : '';
      final anom = report.anomalies.isNotEmpty ? '\n\nUnusual spikes:\n• ${report.anomalies.take(2).join('\n• ')}' : '';
      return 'Discretionary Spend Audit (${report.discretionarySpend.formatIndian()} this month):\n${topDisc.isEmpty ? "No discretionary leaks spotted!" : topDisc}$shortages$anom';
    }
    if (mentions('who') || mentions('member') || mentions('family')) {
      final mem = summary.expenseByMember.entries.map((e) => '• ${memberNames[e.key] ?? e.key}: ${e.value.formatIndian()}').join('\n');
      return 'Household Spending ($workspaceName):\nTotal: ${summary.periodExpense.formatIndian()}\n${mem.isEmpty ? "No member expenses yet." : mem}';
    }
    if (q.contains('forecast') || q.contains('next month')) {
      final f = report.forecasts.map((p) => '• ${p.days}d: ${p.projectedBalance.formatIndian()} (net ${p.projectedNet.formatIndian(showSign: true)})').join('\n');
      return 'Cash-Flow Forecast (trailing 90d normalized):\n$f\nIncome Stability: ${report.incomeStabilityScore.round()}/100';
    }
    if (!['summary', 'overview', 'health score', 'budget', 'balance'].any(mentions)) {
      return 'I can log transactions & tasks directly, or answer questions about your ledger:\n'
          '• “snacks today 120 from gpay”\n'
          '• “set grocery budget 8000”\n'
          '• “add goal laptop 60000”\n'
          '• “remind electricity bill 1500”\n'
          '• “last time milk price” / “my budgets” / “unpaid bills”\n'
          '• “compare groceries with last month” / “recent transactions”';
    }

    final top = summary.expenseByCategory.entries.take(4).map((e) => '• ${e.key}: ${e.value.formatIndian()}').join('\n');
    return 'Summary for $workspaceName (This Month):\nIncome: ${summary.periodIncome.formatIndian()}\nExpenses: ${summary.periodExpense.formatIndian()}\nEssential: ${report.essentialSpend.formatIndian()} | Discretionary: ${report.discretionarySpend.formatIndian()}\nHealth Score: ${report.healthScore.score}/100 (${report.healthScore.grade})\n\n${top.isEmpty ? "Add transactions to see breakdowns." : "Top categories:\n$top"}';
  }

  static Money _categoryTotal(FinancialSummary summary, Set<String> categories) =>
      categories.fold(Money.zero, (total, name) => total + (summary.expenseByCategory[name] ?? Money.zero));
}
