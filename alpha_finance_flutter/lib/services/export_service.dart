import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../core/double_entry_engine.dart';
import '../core/money.dart';
import '../core/splitwise_engine.dart';

class ExportInvestmentRow {
  final String name;
  final String type;
  final double quantity;
  final Money costTotal;
  final Money currentTotal;
  const ExportInvestmentRow({
    required this.name,
    required this.type,
    required this.quantity,
    required this.costTotal,
    required this.currentTotal,
  });
}

class ExportService {
  static final _dateFmt = DateFormat('dd MMM yyyy');

  static Future<void> exportAndShare({
    required String format, // csv | xlsx | pdf
    required String workspaceName,
    required FinancialSummary summary,
    required List<JournalEntryModel> entries,
    required Map<String, String> memberNames,
    List<ExportInvestmentRow> investments = const [],
    SplitwiseSummary? splitwise,
    int? healthScore,
    String? periodLabel,
  }) async {
    final dir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final active = entries.where((e) => !e.isDeleted).toList()
      ..sort((a, b) => b.timestampMillis.compareTo(a.timestampMillis));

    late File file;
    late String mime;

    if (format == 'csv') {
      final rows = <List<dynamic>>[
        ['Date', 'Type', 'Title', 'Merchant', 'Category', 'Method', 'Amount (INR)', 'Reference', 'Member', 'Notes'],
        ...active.map((e) => [
              _dateFmt.format(DateTime.fromMillisecondsSinceEpoch(e.timestampMillis)),
              e.kind.displayName,
              _safeCsv(e.title),
              _safeCsv(e.merchant),
              _safeCsv(e.primaryCategory),
              e.paymentMethod.displayName,
              e.amount.rupees.toStringAsFixed(2),
              _safeCsv(e.referenceId),
              _safeCsv(memberNames[e.memberId] ?? 'Self'),
              _safeCsv(e.notes),
            ]),
      ];
      final csvStr = '\uFEFF${csv.encode(rows)}';
      file = File('${dir.path}/AlphaFinance_$ts.csv');
      await file.writeAsBytes(utf8.encode(csvStr));
      mime = 'text/csv';
    } else if (format == 'xlsx') {
      final bytes = buildExcelBytes(
        workspaceName: workspaceName,
        summary: summary,
        entries: active,
        memberNames: memberNames,
        investments: investments,
        splitwise: splitwise,
        healthScore: healthScore,
        periodLabel: periodLabel,
      );
      file = File('${dir.path}/AlphaFinance_$ts.xlsx');
      await file.writeAsBytes(bytes);
      mime = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    } else {
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (_) => [
            pw.Header(
              level: 0,
              child: pw.Text('Alpha Finance — $workspaceName Report', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            ),
            if (periodLabel != null) pw.Text('Reporting period: $periodLabel'),
            pw.Text('Balances reflect the current visible ledger.'),
            pw.Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _pdfStat('Net Worth', summary.netWorth.formatIndian(symbol: 'Rs.')),
                _pdfStat('Cash in Hand', summary.cashInHand.formatIndian(symbol: 'Rs.')),
                _pdfStat('Income', summary.periodIncome.formatIndian(symbol: 'Rs.')),
                _pdfStat('Expenses', summary.periodExpense.formatIndian(symbol: 'Rs.')),
                _pdfStat('Savings Rate', '${summary.savingsRatePercent.toInt()}%'),
              ],
            ),
            pw.SizedBox(height: 16),
            if (active.length > 100)
              pw.Text('Showing the 100 most recent of ${active.length} visible entries. CSV and Excel include the full selection.'),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Type', 'Merchant', 'Category', 'Amount'],
              data: active.take(100).map((e) => [
                    _dateFmt.format(DateTime.fromMillisecondsSinceEpoch(e.timestampMillis)),
                    e.kind.displayName,
                    e.merchant.isNotEmpty ? e.merchant : e.title,
                    e.primaryCategory,
                    e.amount.formatIndian(symbol: 'Rs.'),
                  ]).toList(),
            ),
          ],
        ),
      );
      file = File('${dir.path}/AlphaFinance_$ts.pdf');
      await file.writeAsBytes(await doc.save());
      mime = 'application/pdf';
    }

    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: mime)], text: 'Alpha Finance ($workspaceName)'),
    );
  }

  /// Builds a rich 6-sheet Excel (.xlsx) workbook (pure function — unit-testable!).
  static List<int> buildExcelBytes({
    required String workspaceName,
    required FinancialSummary summary,
    required List<JournalEntryModel> entries,
    required Map<String, String> memberNames,
    List<ExportInvestmentRow> investments = const [],
    SplitwiseSummary? splitwise,
    int? healthScore,
    String? periodLabel,
  }) {
    final excel = Excel.createExcel();
    final sum = excel['Summary'];
    excel.setDefaultSheet('Summary');
    sum.appendRow([TextCellValue('Alpha Finance Multi-Sheet Workbook'), TextCellValue(workspaceName)]);
    sum.appendRow([TextCellValue('Generated At'), TextCellValue(DateFormat('dd MMM yyyy HH:mm').format(DateTime.now()))]);
    if (periodLabel != null) {
      sum.appendRow([TextCellValue('Reporting Period'), TextCellValue(periodLabel)]);
    }
    sum.appendRow([TextCellValue('Net Worth (INR)'), DoubleCellValue(summary.netWorth.rupees)]);
    sum.appendRow([TextCellValue('Total Assets (INR)'), DoubleCellValue(summary.totalAssets.rupees)]);
    sum.appendRow([TextCellValue('Total Liabilities (INR)'), DoubleCellValue(summary.totalLiabilities.rupees)]);
    sum.appendRow([TextCellValue('Cash in Hand (INR)'), DoubleCellValue(summary.cashInHand.rupees)]);
    sum.appendRow([TextCellValue('Bank & UPI (INR)'), DoubleCellValue(summary.bankAndUpi.rupees)]);
    sum.appendRow([TextCellValue('Credit Card Dues (INR)'), DoubleCellValue(summary.creditCardDue.rupees)]);
    sum.appendRow([TextCellValue('Loans Due (INR)'), DoubleCellValue(summary.loansDue.rupees)]);
    sum.appendRow([TextCellValue('Period Income (INR)'), DoubleCellValue(summary.periodIncome.rupees)]);
    sum.appendRow([TextCellValue('Period Expenses (INR)'), DoubleCellValue(summary.periodExpense.rupees)]);
    sum.appendRow([TextCellValue('Net Savings (INR)'), DoubleCellValue(summary.netSavings.rupees)]);
    sum.appendRow([TextCellValue('Savings Rate (%)'), DoubleCellValue(summary.savingsRatePercent)]);
    if (healthScore != null) {
      sum.appendRow([TextCellValue('Financial Health Score (/100)'), IntCellValue(healthScore)]);
    }

    // Sheet 2: Transactions
    final txSheet = excel['Transactions'];
    txSheet.appendRow([
      TextCellValue('Date'), TextCellValue('Type'), TextCellValue('Merchant'),
      TextCellValue('Category'), TextCellValue('Method'), TextCellValue('Amount (INR)'),
      TextCellValue('Reference'), TextCellValue('Member'), TextCellValue('Status'),
    ]);
    for (final e in entries) {
      txSheet.appendRow([
        TextCellValue(_dateFmt.format(DateTime.fromMillisecondsSinceEpoch(e.timestampMillis))),
        TextCellValue(e.kind.displayName),
        TextCellValue(e.merchant.isNotEmpty ? e.merchant : e.title),
        TextCellValue(e.primaryCategory),
        TextCellValue(e.paymentMethod.displayName),
        DoubleCellValue(e.amount.rupees),
        TextCellValue(e.referenceId),
        TextCellValue(memberNames[e.memberId] ?? 'Self'),
        TextCellValue(e.reconciliationStatus),
      ]);
    }

    // Sheet 3: Categories
    final catSheet = excel['Categories'];
    catSheet.appendRow([TextCellValue('Category'), TextCellValue('Spent (INR)'), TextCellValue('Share (%)')]);
    for (final e in summary.expenseByCategory.entries) {
      catSheet.appendRow([
        TextCellValue(e.key),
        DoubleCellValue(e.value.rupees),
        DoubleCellValue(e.value.percentageOf(summary.periodExpense)),
      ]);
    }

    // Sheet 4: Members
    final memSheet = excel['Members'];
    memSheet.appendRow([TextCellValue('Member'), TextCellValue('Spent (INR)'), TextCellValue('Net Splitwise Balance (INR)')]);
    for (final e in summary.expenseByMember.entries) {
      final net = splitwise?.netBalanceByMember[e.key] ?? Money.zero;
      memSheet.appendRow([
        TextCellValue(memberNames[e.key] ?? e.key),
        DoubleCellValue(e.value.rupees),
        DoubleCellValue(net.rupees),
      ]);
    }

    // Sheet 5: Investments (privacy-filtered!)
    final invSheet = excel['Investments'];
    invSheet.appendRow([
      TextCellValue('Asset'), TextCellValue('Type'), TextCellValue('Quantity'),
      TextCellValue('Cost (INR)'), TextCellValue('Current Value (INR)'), TextCellValue('P&L (INR)'),
    ]);
    for (final i in investments) {
      invSheet.appendRow([
        TextCellValue(i.name),
        TextCellValue(i.type),
        DoubleCellValue(i.quantity),
        DoubleCellValue(i.costTotal.rupees),
        DoubleCellValue(i.currentTotal.rupees),
        DoubleCellValue((i.currentTotal - i.costTotal).rupees),
      ]);
    }

    // Sheet 6: Splitwise Settlements
    final setSheet = excel['Settlements'];
    setSheet.appendRow([TextCellValue('From (Owes)'), TextCellValue('To (Owed)'), TextCellValue('Amount (INR)')]);
    for (final tr in splitwise?.simplifiedTransfers ?? const <SettlementTransfer>[]) {
      setSheet.appendRow([
        TextCellValue(memberNames[tr.fromMemberId] ?? tr.fromMemberId),
        TextCellValue(memberNames[tr.toMemberId] ?? tr.toMemberId),
        DoubleCellValue(tr.amount.rupees),
      ]);
    }

    return excel.encode()!;
  }

  static pw.Widget _pdfStat(String label, String val) => pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400), borderRadius: pw.BorderRadius.circular(6)),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            pw.Text(val, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      );

  static String _safeCsv(String v) =>
      (v.isNotEmpty && ['=', '+', '@'].contains(v[0])) ? "'$v" : v;
}
