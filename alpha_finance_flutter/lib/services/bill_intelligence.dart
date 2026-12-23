import '../core/domain.dart';
import '../core/money.dart';
import '../domain/models/bill_models.dart';
import 'ai_service.dart';
import 'ocr_service.dart';

export '../domain/models/bill_models.dart';

class _TableColumnMap {
  final int nameCol;
  final int? qtyCol;
  final int? rateCol;
  final int? amountCol;
  final int? hsnCol;
  final int? mrpCol;

  const _TableColumnMap({
    required this.nameCol,
    this.qtyCol,
    this.rateCol,
    this.amountCol,
    this.hsnCol,
    this.mrpCol,
  });
}

/// Intelligent multi-bill parser for Indian retail, grocery, restaurant,
/// food-delivery, pharmacy, hospital/lab, utility, fuel, e-commerce, travel,
/// and UPI receipts.
class BillIntelligence {
  static final RegExp _noiseLine = RegExp(
    r'(gstin|gst\s*no|fssai|cin\s*[:\-]|pan\s*no|tin\s*no|'
    r'phone\s*[:\-]|tel\s*[:\-]|mob\s*[:\-]|ph\s*[:\-]|helpline|customer\s*care|'
    r'www\.|https?://|@gmail|@yahoo|thank\s*you|visit\s*again|have\s*a\s*nice|'
    r'goods\s*once\s*sold|terms\s*&?\s*conditions|subject\s*to|jurisdiction|'
    r'powered\s*by|computer\s*generated|authorized\s*signatory|e\.\s*&\s*o\.e|'
    r'cashier\s*[:\-]|server\s*[:\-]|steward\s*[:\-]|table\s*no|kot\s*no|'
    r'token\s*no|pax\s*[:\-]|reg\s*no|dl\s*no|drug\s*lic|batch\s*[:\-]|'
    r'exp\s*date|mfg\s*date|billed\s*by|sold\s*by|ship\s*to|billing\s*address|'
    r'shipping\s*address|place\s*of\s*supply|state\s*code|sac\s*code|'
    r'mrp\s+qty\s+|cash\s*tendered|tendered|change\s*(?:due|back)?|balance\s*due|'
    r'amount\s*in\s*words|rupees\s+only|total\s*items|total\s*qty|no\.?\s*of\s*items|'
    r'debit\s*card\s*ending|card\s*no\.?\s*\*|auth\s*code|terminal\s*id|'
    r'upi\s*ref|utr\s*[:\-]|transaction\s*id|google\s*transaction|'
    r'paid\s*(?:via|using|by)\s*(?:upi|gpay|phonepe|paytm|card|cash)|'
    r'^\s*[-=_*.|]{3,}\s*$)',
    caseSensitive: false,
  );

  static final RegExp _tableHeaderLine = RegExp(
    r'(?:item|particulars?|description|product|medicine|test\s*name|service)'
    r'.*(?:qty|qnty|rate|mrp|amount|amt|total|price|value)',
    caseSensitive: false,
  );

  static final RegExp _hsnSummaryHeader = RegExp(
    r'^\s*(?:hsn\s*/?\s*sac\s*(?:summary|wise)|hsn\s+summary|tax\s+summary|gst\s+breakup|tax\s+analysis)\b',
    caseSensitive: false,
  );

  static final RegExp _summaryTotalLine = RegExp(
    r'\b(grand\s*total|net\s*(?:payable|total|amount|amt|bill)|'
    r'total\s*(?:payable|amount|amt|bill|due|incl|value|to\s*pay)|'
    r'bill\s*(?:total|amount|amt)|amount\s*(?:payable|paid|due)|'
    r'to\s*pay|you\s*pay|final\s*(?:total|amount)|invoice\s*total|'
    r'total\s*inr|total\s*after\s*tax|net\s*amt\s*payable|'
    r'कुल\s*राशि|कुल\s*देय|மொத்த\s*தொகை|மொத்தம்|தொகை)\b',
    caseSensitive: false,
  );

  static final RegExp _subtotalLine = RegExp(
    r'\b(sub\s*[- ]?total|item\s*total|items\s*total|gross\s*(?:total|amount)|'
    r'taxable\s*(?:value|amount|amt)|total\s*before\s*tax|food\s*total|'
    r'medicine\s*total|base\s*amount|bill\s*value)\b',
    caseSensitive: false,
  );

  static final RegExp _taxLine = RegExp(
    r'\b(cgst|sgst|igst|utgst|gst|cess|vat|service\s*tax|electricity\s*duty|'
    r'elec\.?\s*duty|tcs|tds|state\s*tax|central\s*tax|total\s*tax|'
    r'taxes\s*(?:&|and)\s*(?:restaurant\s*)?charges?|gst\s*(?:&|and)\s*(?:restaurant\s*)?charges?)\b',
    caseSensitive: false,
  );

  static final RegExp _discountLine = RegExp(
    r'\b(discount|disc\.?|coupon(?:\s*applied)?|promo(?:\s*code)?|offer|'
    r'you\s*saved|total\s*savings?|savings?|subsidy|rebate|cashback|'
    r'loyalty|member(?:ship)?\s*disc|instant\s*off|insurance\s*adj|'
    r'tpa\s*adj|less\s*[:\-]|தள்ளுபடி|छूट)\b',
    caseSensitive: false,
  );

  static final RegExp _roundOffLine = RegExp(
    r'\b(round\s*[- ]?off|rounding|r/off|rnd\s*off)\b',
    caseSensitive: false,
  );

  static final RegExp _chargeLine = RegExp(
    r'\b(delivery\s*(?:fee|charge|charges|partner\s*fee)?|'
    r'packing\s*(?:fee|charge|charges)?|packaging\s*(?:fee|charge|charges)?|'
    r'restaurant\s*(?:charge|packaging)|platform\s*(?:fee|charge)|'
    r'handling\s*(?:fee|charge)|convenience\s*(?:fee|charge)|'
    r'service\s*(?:charge|charges|fee)|surge\s*(?:fee|charge)?|'
    r'toll\s*(?:fee|charge|charges)?|airport\s*(?:fee|charge)|'
    r'parking\s*(?:fee|charge)?|booking\s*(?:fee|charge)|'
    r'shipping\s*(?:fee|charge|handling)?|cod\s*fee|small\s*cart\s*fee|'
    r'rain\s*fee|tip\b|delivery\s*tip|gratuity|'
    r'fixed\s*(?:charge|charges)|demand\s*(?:charge|charges)|'
    r'fuel\s*(?:surcharge|adj(?:ustment)?)|fac\b|fppca|meter\s*rent|'
    r'arrears?|late\s*(?:fee|payment\s*charge|surcharge)|surcharge|'
    r'other\s*charges?|misc\s*charges?|bag\s*charge|carry\s*bag|'
    r'waiting\s*(?:fee|charge)|distance\s*fee)\b',
    caseSensitive: false,
  );

  static final RegExp _utilityEnergyLine = RegExp(
    r'\b(energy\s*(?:charge|charges)|consumption\s*charge|power\s*charge|water\s*charge|gas\s*charge|monthly\s*rental|plan\s*rental)\b',
    caseSensitive: false,
  );

  static final RegExp _pureTotalKeyword = RegExp(
    r'^\s*(?:total|grand\s*total|net\s*total|amount|payable|कुल|மொத்தம்)\b',
    caseSensitive: false,
  );

  static final RegExp _unitToken = RegExp(
    r'\b(\d+(?:\.\d{1,3})?)\s*(kg|kgs|g|gm|gms|gram|grams|l|ltr|ltrs|litre|litres|liter|ml|pcs?|pc|pack|pkt|pkts|box|btl|bottle|nos?|unit|units|kwh|tab|tabs|cap|caps|strip|strips|sachet|dozen|dz)\b',
    caseSensitive: false,
  );

  static final RegExp _taxRateToken = RegExp(r'@?\s*(\d{1,2}(?:\.\d{1,2})?)\s*%');

  /// Detects the true bill type from the full OCR text.
  /// Intentionally checks bill-domain signals BEFORE payment-app names
  /// so a DMart/Swiggy/Apollo bill paid via PhonePe is NOT misclassified as UPI transfer.
  static BillType detectBillType(String text, {String merchant = ''}) {
    final l = '$merchant\n$text'.toLowerCase();

    final hasItemizedSignals = RegExp(
      r'\b(qty|quantity|mrp|rate|hsn|cgst|sgst|igst|sub\s*total|subtotal|item\s*total|'
      r'tax\s*invoice|cash\s*memo|bill\s*no|invoice\s*no|table\s*no|kot|unit\s*price|'
      r'units\s*consumed|litre|ltr|kwh|delivery\s*fee|packaging|platform\s*fee|'
      r'service\s*charge|consultation\s*fee|energy\s*charge|fuel\s*pump|nozzle|'
      r'grand\s*total|net\s*payable|to\s*pay)\b',
      caseSensitive: false,
    ).hasMatch(l);

    // 0. Pure UPI payment app screenshot (no itemized bill signals!).
    // Prevents "Google Pay • Paid to Swiggy" from losing its UPI source & spawning fake line items.
    final looksLikeUpiShot = RegExp(
      r'(google\s*pay|google\s*transaction\s*id|phonepe|paytm|bhim|amazon\s*pay|'
      r'paid\s+to|received\s+from|transaction\s+successful|payment\s+successful|'
      r'payment\s+failed|upi\s+transaction\s+id|upi\s+ref|utr\s*[:\-])',
      caseSensitive: false,
    ).hasMatch(l);
    if (looksLikeUpiShot && !hasItemizedSignals) {
      return BillType.upiTransfer;
    }

    // 1. Utility Bills (electricity, water, gas, broadband, telecom)
    if (RegExp(
      r'\b(bescom|msedcl|tangedco|tneb|bses|tata\s*power|adani\s*electricity|cesc|uhbvn|dhbvn|pspcl|kseb|tsnpdcl|'
      r'electricity\s*bill|energy\s*charge|meter\s*reading|prev(?:ious)?\s*reading|curr(?:ent)?\s*reading|'
      r'units\s*consumed|kwh|kvarh|billing\s*cycle|consumer\s*no|ca\s*number|service\s*connection|'
      r'water\s*bill|bwssb|djb|piped\s*gas|indane|hp\s*gas|bharat\s*gas|mahanagar\s*gas|igl|'
      r'broadband|fiber\s*bill|postpaid\s*bill|act\s*fibernet|jiofiber|airtel\s*xstream)\b',
      caseSensitive: false,
    ).hasMatch(l)) {
      return BillType.utility;
    }

    // 2. Fuel Pump Receipts
    if (RegExp(
      r'\b(indianoil|iocl|bharat\s*petroleum|bpcl|hindustan\s*petroleum|hpcl|hp\s*petrol|nayara|'
      r'shell\s*india|petrol|diesel|hsd\b|ms\b.*litre|cng\s*station|fuel\s*pump|nozzle|pump\s*no|'
      r'rate/l|rs\.?/l|density|volume\s*[:\-]?\s*\d|xp95)\b',
      caseSensitive: false,
    ).hasMatch(l)) {
      return BillType.fuel;
    }

    // 3. Hospital / Diagnostic Lab
    if (RegExp(
      r'\b(hospital|nursing\s*home|diagnostics?|pathology|diagnostic\s*lab|ipd|opd|'
      r'patient\s*name|uhid|mrn|doctor|dr\.|consultation\s*fee|ward\s*charge|room\s*rent|'
      r'blood\s*test|cbc|hba1c|lft|rft|tsh|x[\- ]?ray|mri|ct\s*scan|ultrasound|ecg|discharge\s*summary|'
      r'thyrocare|lal\s*path|metropolis)\b',
      caseSensitive: false,
    ).hasMatch(l)) {
      return BillType.hospital;
    }

    // 4. Pharmacy / Medical Store
    if (RegExp(
      r'\b(pharmacy|apollo\s*pharmacy|medplus|tata\s*1mg|1mg|pharmeasy|netmeds|wellness\s*forever|'
      r'chemist|druggist|medical\s*hall|medical\s*store|drug\s*lic|dl\s*no|rx\s*no|'
      r'tablet|capsule|syrup|ointment|paracetamol|amoxicillin|batch\s*no)\b',
      caseSensitive: false,
    ).hasMatch(l)) {
      return BillType.pharmacy;
    }

    // 5. Restaurant / Food Delivery
    if (RegExp(
      r'\b(swiggy|zomato|restaurant|cafe|bakery|bistro|kitchen|biryani|dosa|idli|paneer|'
      r'tandoori|masala|pizza|burger|coffee|tea\s*stall|dining|dine[\- ]?in|takeaway|'
      r'kot\b|table\s*no|steward|waiter|pax\b|fssai|packaging\s*charge|restaurant\s*charge|'
      r'starbucks|dominos|mcdonald|kfc|subway|barbeque\s*nation|haldiram|saravana\s*bhavan|a2b)\b',
      caseSensitive: false,
    ).hasMatch(l)) {
      if (l.contains('instamart')) {
        return BillType.grocery;
      }
      return BillType.restaurant;
    }

    // 6. Grocery / Supermarket / Quick Commerce
    if (RegExp(
      r'\b(dmart|avenue\s*supermarts|reliance\s*smart|bigbasket|blinkit|grofers|zepto|instamart|'
      r'more\s*megastore|spencer|spar|star\s*bazaar|lulu\s*hypermarket|supermarket|hypermarket|'
      r'kirana|provision\s*store|departmental|grocery|groceries|vegetables?|fruits?|milk|curd|atta|rice|dal|oil|sugar|salt|'
      r'किराना|सब्जी|மளிகை|காய்கறி)\b',
      caseSensitive: false,
    ).hasMatch(l)) {
      return BillType.grocery;
    }

    // 7. Travel / Ride / Cab
    if (RegExp(
      r'\b(uber|ola\s*cabs?|rapido|namma\s*yatri|irctc|indigo|air\s*india|vistara|akasa|spicejet|'
      r'makemytrip|goibibo|redbus|pnr|boarding\s*pass|base\s*fare|distance\s*fare|trip\s*fare|'
      r'ride\s*fare|pickup|drop[\- ]?off|surge|driver)\b',
      caseSensitive: false,
    ).hasMatch(l)) {
      return BillType.travel;
    }

    // 8. E-Commerce / Retail Shopping
    if (RegExp(
      r'\b(amazon\.in|flipkart|myntra|ajio|nykaa|meesho|croma|reliance\s*digital|vijay\s*sales|'
      r'decathlon|zudio|westside|pantaloons|lifestyle|shoppers\s*stop|ikea|tax\s*invoice.*sold\s*by|'
      r'order\s*summary|shipping\s*address|billing\s*address|sold\s*by|delivery\s*charges)\b',
      caseSensitive: false,
    ).hasMatch(l)) {
      return BillType.ecommerce;
    }

    return BillType.generalReceipt;
  }

  /// Extracts full structured breakdown from row-reconstructed OCR text.
  /// Pass [rowData] from [OcrExtractionResult] to leverage font-height and
  /// column-cell hints for headers, tables, and bold grand totals.
  static BillBreakdown analyze(
    String rawText, {
    required String merchant,
    required Money? fallbackTotal,
    required int? dateMillis,
    required PaymentMethod paymentMethod,
    BillType? forcedBillType,
    List<OcrRowData>? rowData,
    Map<String, String> learned = const {},
  }) {
    final normalized = OcrService.normalizeOcrText(rawText);
    final billType = forcedBillType ?? detectBillType(normalized, merchant: merchant);
    final lines = normalized
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final components = <BillComponent>[];
    final metadata = <String, String>{};
    final invoiceNo = _extractInvoiceNumber(normalized);
    _extractDomainMetadata(normalized, billType, metadata);

    Money? printedGrandTotal;
    Money? largeFontTotal;
    Money? printedSubtotal;
    final candidateTotals = <Money>[];

    // Special-case fuel pump receipt: extract fuel component, then keep scanning
    // so additional items on the same slip (engine oil, coolant, wash) aren't lost!
    String? fuelProductAdded;
    if (billType == BillType.fuel) {
      final fuelComp = _extractFuelComponent(normalized);
      if (fuelComp != null) {
        components.add(fuelComp);
        fuelProductAdded = fuelComp.name.toLowerCase();
      }
    }

    // Track column header mapping and HSN summary block boundaries.
    _TableColumnMap? activeColumns;
    var inHsnSummary = false;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final rowMeta = (rowData != null && i < rowData.length) ? rowData[i] : null;

      // Stop reading line items/duplicate taxes once HSN/SAC summary section starts
      if (_hsnSummaryHeader.hasMatch(line)) {
        inHsnSummary = true;
        continue;
      }

      // Always allow Grand Total detection even after HSN summary
      if (_summaryTotalLine.hasMatch(line) ||
          (_pureTotalKeyword.hasMatch(line) &&
              !_taxLine.hasMatch(line) &&
              !_discountLine.hasMatch(line))) {
        final amt = _extractLastAmount(line);
        if (amt != null && amt.isPositive) {
          candidateTotals.add(amt);
          if (RegExp(
            r'(grand\s*total|net\s*(?:payable|total|amount|bill)|amount\s*(?:payable|paid)|to\s*pay|bill\s*(?:total|amount)|you\s*pay|invoice\s*total)',
            caseSensitive: false,
          ).hasMatch(line)) {
            printedGrandTotal =
                (printedGrandTotal == null || amt.paise >= printedGrandTotal.paise)
                    ? amt
                    : printedGrandTotal;
          }
          if (rowMeta != null &&
              rowMeta.relativeHeight >= 1.25 &&
              i >= lines.length ~/ 2) {
            largeFontTotal =
                (largeFontTotal == null || amt.paise >= largeFontTotal.paise)
                    ? amt
                    : largeFontTotal;
          }
        }
        continue;
      }

      if (inHsnSummary) {
        continue;
      }

      // Detect table header row to map column indices accurately
      if (_tableHeaderLine.hasMatch(line)) {
        final cells = rowMeta != null && rowMeta.cells.length >= 2
            ? rowMeta.cells
            : line.split(RegExp(r'\s{2,}|\|')).map((c) => c.trim()).where((c) => c.isNotEmpty).toList();
        activeColumns = _inferColumns(cells);
        continue;
      }

      if (_noiseLine.hasMatch(line)) {
        continue;
      }

      // Handle explicit round-off first (can be negative, e.g. -0.35)
      if (_roundOffLine.hasMatch(line)) {
        final ro = _extractLastSignedAmount(line, allowSmall: true);
        if (ro != null && ro.abs().paise <= 500) {
          components.add(BillComponent(
            name: _cleanLabel(line, defaultLabel: 'Round Off'),
            category: billType.defaultCategory,
            amount: ro,
            kind: BillComponentKind.roundOff,
          ));
        }
        continue;
      }

      // Skip and record subtotal (never add as an item!)
      if (_subtotalLine.hasMatch(line)) {
        final amt = _extractLastAmount(line);
        if (amt != null && amt.isPositive) {
          printedSubtotal =
              (printedSubtotal == null || amt.paise > printedSubtotal.paise)
                  ? amt
                  : printedSubtotal;
        }
        continue;
      }

      // Tax lines (CGST / SGST / IGST / GST / VAT / Electricity Duty / Cess)
      if (_taxLine.hasMatch(line)) {
        final splitTaxes = _extractSplitTaxesOnSingleRow(line, billType);
        if (splitTaxes.isNotEmpty) {
          for (final t in splitTaxes) {
            if (!_isDuplicateTax(components, t.name, t.amount)) {
              components.add(t);
            }
          }
          continue;
        }
        final amt = _extractLastAmount(line);
        if (amt != null && amt.isPositive) {
          final rateMatch = _taxRateToken.firstMatch(line);
          final rate =
              rateMatch != null ? double.tryParse(rateMatch.group(1)!) : null;
          // Guard against picking up bare "CGST 2.5" rate with no rupee amount
          final looksLikeRateOnly = rate == null &&
              !line.contains('₹') &&
              !RegExp(r'\brs\.?\b', caseSensitive: false).hasMatch(line) &&
              amt.paise <= 2800 &&
              const {250, 500, 600, 900, 1200, 1400, 1800, 2800}.contains(amt.paise) &&
              RegExp(r'^\s*(?:cgst|sgst|igst|utgst|gst)\s+\d+(?:\.\d{1,2})?\s*$',
                      caseSensitive: false)
                  .hasMatch(line);
          if (!looksLikeRateOnly) {
            final label = _cleanTaxLabel(line);
            if (!_isDuplicateTax(components, label, amt)) {
              components.add(BillComponent(
                name: label,
                category: billType.defaultCategory,
                amount: amt,
                kind: BillComponentKind.tax,
                taxRatePercent: rate,
              ));
            }
          }
        }
        continue;
      }

      // Discount / Coupon / Savings / Subsidy lines
      if (_discountLine.hasMatch(line)) {
        final amt = _extractLastAmount(line);
        if (amt != null && amt.isPositive) {
          final label = _cleanLabel(line, defaultLabel: 'Discount');
          if (!components.any((c) =>
              c.kind == BillComponentKind.discount &&
              c.amount == amt &&
              c.name == label)) {
            components.add(BillComponent(
              name: label,
              category: billType.defaultCategory,
              amount: amt.abs(),
              kind: BillComponentKind.discount,
            ));
          }
        }
        continue;
      }

      // Fees / Charges (delivery, packaging, platform, service charge, toll, fixed/fuel surcharge)
      if (_chargeLine.hasMatch(line)) {
        final amt = _extractLastAmount(line);
        if (amt != null && amt.isPositive) {
          final label = _cleanLabel(line, defaultLabel: 'Service Charge');
          components.add(BillComponent(
            name: label,
            category: billType.defaultCategory,
            amount: amt,
            kind: BillComponentKind.charge,
          ));
        }
        continue;
      }

      // Utility energy/water/gas/plan charges count as primary items
      if (billType == BillType.utility && _utilityEnergyLine.hasMatch(line)) {
        final amt = _extractLastAmount(line);
        if (amt != null && amt.isPositive) {
          components.add(BillComponent(
            name: _cleanLabel(line, defaultLabel: 'Energy Charge'),
            category: 'Utilities & Bills',
            amount: amt,
            kind: BillComponentKind.item,
          ));
          continue;
        }
      }

      // Don't extract random lines from pure UPI transfer screenshots
      if (billType == BillType.upiTransfer) {
        continue;
      }

      // Skip duplicate fuel key-value lines that already fed `_extractFuelComponent`
      if (billType == BillType.fuel &&
          fuelProductAdded != null &&
          RegExp(r'^(?:rate|volume|qty|density|nozzle|pump|product|sale|amount|litres?|ltrs?)\b',
                  caseSensitive: false)
              .hasMatch(line)) {
        continue;
      }

      // Visual large-font standalone total in the bottom half of the receipt
      if (rowMeta != null &&
          rowMeta.relativeHeight >= 1.35 &&
          i >= lines.length ~/ 2 &&
          RegExp(r'^[₹Rs.\s]*[\d,]+(?:\.\d{2})?$', caseSensitive: false)
              .hasMatch(line)) {
        final amt = Money.parseOrNull(line);
        if (amt != null && amt.isPositive) {
          largeFontTotal =
              (largeFontTotal == null || amt.paise >= largeFontTotal.paise)
                  ? amt
                  : largeFontTotal;
        }
        continue;
      }

      // Try column-mapped parsing first when we recognized a header row
      BillComponent? parsedItem;
      if (activeColumns != null && rowMeta != null && rowMeta.cells.length >= 3) {
        parsedItem = _parseByColumns(
          rowMeta.cells,
          activeColumns,
          billType: billType,
          learned: learned,
        );
      }

      // Try general structured bill line-item parsing
      parsedItem ??=
          _parseItemLine(line, billType: billType, learned: learned);

      // Handle wrapped two-line items:
      // "Tata Sampann Toor Dal 1kg" on line i, "2  165.00  330.00" (or "₹180.00") on line i+1
      if (parsedItem == null &&
          i + 1 < lines.length &&
          _looksLikePureItemName(line) &&
          _looksLikePriceOnlyRow(lines[i + 1])) {
        parsedItem = _parseWrappedItem(
          line,
          lines[i + 1],
          billType: billType,
          learned: learned,
        );
        if (parsedItem != null) {
          i++;
        }
      }

      // Avoid duplicating fuel line already parsed from key-value block
      if (parsedItem != null &&
          fuelProductAdded != null &&
          parsedItem.name.toLowerCase().contains(fuelProductAdded)) {
        continue;
      }

      if (parsedItem != null && components.length < 80) {
        components.add(parsedItem);
      }
    }

    final itemSum = components
        .where((c) => c.kind == BillComponentKind.item)
        .fold<int>(0, (s, c) => s + c.amount.paise);
    final taxSum = components
        .where((c) => c.kind == BillComponentKind.tax)
        .fold<int>(0, (s, c) => s + c.amount.paise);
    final chargeSum = components
        .where((c) => c.kind == BillComponentKind.charge)
        .fold<int>(0, (s, c) => s + c.amount.paise);
    final discSum = components
        .where((c) => c.kind == BillComponentKind.discount)
        .fold<int>(0, (s, c) => s + c.amount.paise);
    final roundSum = components
        .where((c) => c.kind == BillComponentKind.roundOff)
        .fold<int>(0, (s, c) => s + c.amount.paise);
    final computedTotal = itemSum + taxSum + chargeSum - discSum + roundSum;

    // Resolve the most trustworthy Grand Total across printed label, visual height,
    // candidate totals, fallback total, and component sum.
    Money resolvedTotal;
    if (printedGrandTotal != null && printedGrandTotal.isPositive) {
      resolvedTotal = printedGrandTotal;
    } else if (largeFontTotal != null &&
        largeFontTotal.isPositive &&
        (computedTotal <= 0 ||
            (largeFontTotal.paise - computedTotal).abs() <=
                (computedTotal * 0.25).clamp(200, 15000))) {
      resolvedTotal = largeFontTotal;
    } else if (candidateTotals.isNotEmpty) {
      candidateTotals.sort((a, b) => b.paise.compareTo(a.paise));
      resolvedTotal = candidateTotals.first;
    } else if (fallbackTotal != null && fallbackTotal.isPositive) {
      resolvedTotal = fallbackTotal;
    } else if (computedTotal > 0) {
      resolvedTotal = Money(computedTotal);
    } else {
      resolvedTotal = Money.zero;
    }

    if (computedTotal > 0 &&
        itemSum > 0 &&
        resolvedTotal.paise < (computedTotal * 0.5).round() &&
        printedGrandTotal == null) {
      resolvedTotal = Money(computedTotal);
    }

    final effectiveSubtotal =
        printedSubtotal ?? (itemSum > 0 ? Money(itemSum) : Money.zero);

    return BillBreakdown(
      billType: billType,
      merchant: merchant,
      invoiceNumber: invoiceNo,
      billDateMillis: dateMillis,
      paymentMethod: paymentMethod,
      components: components,
      subtotal: effectiveSubtotal,
      taxTotal: Money(taxSum),
      chargesTotal: Money(chargeSum),
      discountTotal: Money(discSum),
      roundOff: Money(roundSum),
      grandTotal: resolvedTotal,
      metadata: metadata,
    );
  }

  /// Categorizes an individual line item using AI rules + bill-type context.
  static String categorizeComponent(
    String itemName,
    BillType billType, {
    Map<String, String> learned = const {},
  }) {
    final pred = AiCategorizer.categorize(itemName, learned: learned);
    if (pred.confidence >= 0.65) {
      return pred.category;
    }

    final l = itemName.toLowerCase();
    // Fine-grained Indian household dictionary for accurate mixed-bill grouping
    if (RegExp(
      r'\b(paneer|curd|dahi|lassi|ghee|butter|cheese|bread|bun|egg|eggs|rice|basmati|atta|wheat|maida|rava|sooji|poha|dal|toor|moong|chana|urad|rajma|sugar|jaggery|salt|masala|turmeric|haldi|chilli|jeera|coriander|oil|mustard|sunflower|groundnut|onion|tomato|potato|garlic|ginger|carrot|beans|spinach|palak|coriander|apple|banana|orange|grape|mango|papaya|chicken|mutton|fish|prawn|almond|cashew|raisin|walnut|dates|biscuit|cookie|noodle|maggi|pasta|oats|cereal|sauce|ketchup|jam|honey|peanut\s*butter|juice|cola|pepsi|coke|sprite|water\s*bottle|mineral\s*water|tea|coffee\s*powder|milk|दूध|सब्जी|चावल|आटा|दाल|பால்|காய்கறி|அரிசி|பருப்பு)\b',
    ).hasMatch(l)) {
      return 'Groceries';
    }
    if (RegExp(
      r'\b(shampoo|conditioner|soap|body\s*wash|face\s*wash|toothpaste|toothbrush|colgate|pepsodent|sensodyne|mouthwash|deodorant|perfume|lotion|cream|moisturizer|sunscreen|razor|shaving|sanitary|pad|tissue|napkin|toilet\s*roll|detergent|surf|ariel|tide|rin|vim|pril|harpic|lizol|phenyl|sanitizer|hand\s*wash|floor\s*cleaner|garbage\s*bag|foil|cling\s*wrap|mop|broom)\b',
    ).hasMatch(l)) {
      return 'Personal Care';
    }
    if (RegExp(
      r'\b(paracetamol|dolo|crocin|aspirin|ibuprofen|vitamin|multivitamin|zinc|calcium|iron|omega|cough|syrup|syr\b|tablet|tab\b|cap\b|capsule|ointment|cream\s*\d|gel\s*\d|drops?\b|inj\b|injection|bandage|band[\- ]?aid|cotton|thermometer|oximeter|mask|glucometer|insulin|antibiotic|antacid|ors\b|electral|consultation|blood|lab|scan|x[\- ]?ray|mri|ct\b|usg|ecg|urine|thyroid|tsh|lipid|hba1c|lft|rft|cbc|vitamin\s*d|vitamin\s*b12)\b|'
      r'\w*(?:cillin|mycin|prazole|sartan|statin|gliflozin|olol|dipine|metformin|zole|fenac|cetirizine)\b',
    ).hasMatch(l)) {
      return 'Healthcare';
    }
    if (RegExp(
      r'\b(biryani|naan|roti|parotta|paratha|dosa|idli|vada|sambar|chutney|uttapam|pongal|fried\s*rice|noodles|manchurian|tikka|curry|gravy|kebab|roll|wrap|sandwich|pizza|burger|fries|momos|thali|meals|combo|dessert|gulab\s*jamun|ice\s*cream|brownie|cake|pastry|mocktail|shake|espresso|latte|cappuccino|americano|chai|filter\s*coffee)\b',
    ).hasMatch(l)) {
      return 'Food & Dining';
    }
    if (RegExp(
      r'\b(petrol|diesel|cng|octane|xp95|power\s*petrol|engine\s*oil|coolant|lubricant|brake\s*oil|puncture|air\s*check|car\s*wash|fastag|toll|parking|fare|ride|cab|auto|distance|waiting\s*time|servicing)\b',
    ).hasMatch(l)) {
      return 'Fuel & Transport';
    }
    if (RegExp(
      r'\b(energy\s*charge|fixed\s*charge|meter\s*rent|electricity|unit|kwh|water|gas|cylinder|lpg|broadband|fiber|plan\s*rental|monthly\s*rental|data\s*pack|recharge)\b',
    ).hasMatch(l)) {
      return 'Utilities & Bills';
    }
    if (RegExp(
      r'\b(cable|charger|adapter|power\s*bank|battery|batteries|earphone|earbud|headphone|mouse|keyboard|usb|bulb|led\b|extension|shirt|t-?shirt|jeans|trouser|pant|saree|kurta|kurti|dress|shoe|sneaker|slipper|sandal|sock|bag|backpack|bottle|flask|container|tiffin|pan\b|kadai|cooker|towel|bedsheet|pillow|curtain|mug|cup|plate|bowl|glass)\b',
    ).hasMatch(l)) {
      return 'Shopping';
    }
    if (RegExp(
      r'\b(notebook|pen\b|pencil|marker|book|textbook|stationery|tuition|exam\s*fee|school|college|course)\b',
    ).hasMatch(l)) {
      return 'Education';
    }
    if (RegExp(
      r'\b(diaper|pampers|huggies|baby\s*food|cerelac|formula|wipes|toy|stroller|feeder|pet\s*food|pedigree|whiskas)\b',
    ).hasMatch(l)) {
      return 'Family & Kids';
    }

    return billType.defaultCategory;
  }

  static _TableColumnMap? _inferColumns(List<String> cells) {
    if (cells.length < 2) {
      return null;
    }
    var nameCol = 0;
    int? qtyCol, rateCol, amountCol, hsnCol, mrpCol;
    for (var i = 0; i < cells.length; i++) {
      final c = cells[i].toLowerCase();
      if (RegExp(r'\b(item|particular|desc|product|medicine|service|test)\b')
          .hasMatch(c)) {
        nameCol = i;
      } else if (RegExp(r'\b(hsn|sac)\b').hasMatch(c)) {
        hsnCol = i;
      } else if (RegExp(r'\b(qty|qnty|quantity|nos|units?)\b').hasMatch(c)) {
        qtyCol = i;
      } else if (RegExp(r'\bmrp\b').hasMatch(c)) {
        mrpCol = i;
      } else if (RegExp(r'\b(rate|unit\s*price|price)\b').hasMatch(c)) {
        rateCol = i;
      } else if (RegExp(r'\b(amt|amount|total|net\s*value|value)\b').hasMatch(c)) {
        amountCol = i;
      }
    }
    amountCol ??= cells.length - 1;
    if (amountCol == nameCol) {
      return null;
    }
    return _TableColumnMap(
      nameCol: nameCol,
      qtyCol: qtyCol,
      rateCol: rateCol,
      amountCol: amountCol,
      hsnCol: hsnCol,
      mrpCol: mrpCol,
    );
  }

  static BillComponent? _parseByColumns(
    List<String> cells,
    _TableColumnMap cols, {
    required BillType billType,
    required Map<String, String> learned,
  }) {
    if (cols.nameCol >= cells.length) {
      return null;
    }
    final rawName = cells[cols.nameCol];
    if (!_looksLikeValidItemName(rawName)) {
      return null;
    }
    final amtIdx = (cols.amountCol != null && cols.amountCol! < cells.length)
        ? cols.amountCol!
        : cells.length - 1;
    final amt = _extractLastAmount(cells[amtIdx]);
    if (amt == null || amt.paise < 100 || amt.paise > 50000000) {
      return null;
    }

    var qty = 1.0;
    if (cols.qtyCol != null &&
        cols.qtyCol! < cells.length &&
        cols.qtyCol != cols.hsnCol) {
      final qm = RegExp(r'(\d+(?:\.\d{1,3})?)').firstMatch(cells[cols.qtyCol!]);
      final parsedQ = qm != null ? double.tryParse(qm.group(1)!) : null;
      if (parsedQ != null && parsedQ > 0 && parsedQ <= 500) {
        qty = parsedQ;
      }
    }

    Money? rate;
    final rateCol = cols.rateCol ?? cols.mrpCol;
    if (rateCol != null && rateCol < cells.length) {
      rate = _extractLastAmount(cells[rateCol]);
    }

    final unitInfo = _extractUnitInfo(rawName);
    final name = _cleanItemName(rawName);
    return BillComponent(
      name: name,
      category: categorizeComponent(name, billType, learned: learned),
      quantity: qty != 1.0 ? qty : (unitInfo.$1 ?? 1.0),
      unit: unitInfo.$2,
      unitPrice: rate,
      amount: amt,
      kind: BillComponentKind.item,
    );
  }

  static List<BillComponent> _extractSplitTaxesOnSingleRow(
    String line,
    BillType billType,
  ) {
    final pat = RegExp(
      r'\b(CGST|SGST|IGST|UTGST|GST|CESS)\s*(?:@?\s*(\d{1,2}(?:\.\d{1,2})?)\s*%)?\s*[:\-=]?\s*(?:₹|Rs\.?)?\s*([\d,]+\.\d{1,2})',
      caseSensitive: false,
    );
    final matches = pat.allMatches(line).toList();
    if (matches.length < 2) {
      return const [];
    }
    final out = <BillComponent>[];
    for (final m in matches) {
      final amt = Money.parseOrNull(m.group(3));
      if (amt == null || !amt.isPositive) {
        continue;
      }
      final base = m.group(1)!.toUpperCase();
      final rate = m.group(2) != null ? double.tryParse(m.group(2)!) : null;
      out.add(BillComponent(
        name: rate != null ? '$base @ ${m.group(2)}%' : base,
        category: billType.defaultCategory,
        amount: amt,
        kind: BillComponentKind.tax,
        taxRatePercent: rate,
      ));
    }
    return out;
  }

  static BillComponent? _parseItemLine(
    String line, {
    required BillType billType,
    required Map<String, String> learned,
  }) {
    // 0. Leading qty food-delivery / KOT style: "2 x Chicken Biryani  ₹480.00" or "1 x Masala Dosa 180"
    final leadMultPat = RegExp(
      r'^(\d{1,2}(?:\.\d{1,2})?)\s*[xX×]\s+([A-Za-z\u0900-\u097F\u0B80-\u0BFF][A-Za-z0-9\u0900-\u097F\u0B80-\u0BFF .,\-()/&+]{1,42}?)\s+(?:₹|Rs\.?|INR)?\s*([\d,]+(?:\.\d{1,2})?)(?:\s*/-)?$',
      caseSensitive: false,
    );
    final lmm = leadMultPat.firstMatch(line);
    if (lmm != null) {
      final qty = double.tryParse(lmm.group(1)!) ?? 1.0;
      final name = _cleanItemName(lmm.group(2)!);
      final amt = Money.parseOrNull(lmm.group(3));
      if (_looksLikeValidItemName(name) &&
          amt != null &&
          amt.paise >= 100 &&
          amt.paise <= 50000000) {
        return BillComponent(
          name: name,
          category: categorizeComponent(name, billType, learned: learned),
          quantity: qty,
          unitPrice: qty > 0 ? Money((amt.paise / qty).round()) : null,
          amount: amt,
          kind: BillComponentKind.item,
        );
      }
    }

    // 1. Inline multiplication pattern: "Chicken Biryani  2 x 240.00  480.00" or "Cold Coffee 2x120 240"
    final multPat = RegExp(
      r'^(?:\d{1,2}[.)]\s+)?(.{2,42}?)\s+(\d+(?:\.\d{1,2})?)\s*[xX×*@]\s*(?:₹|Rs\.?)?\s*([\d,]+(?:\.\d{1,2})?)\s+(?:₹|Rs\.?)?\s*([\d,]+(?:\.\d{1,2})?)(?:\s*/-)?$',
    );
    final mm = multPat.firstMatch(line);
    if (mm != null) {
      final name = _cleanItemName(mm.group(1)!);
      final qty = double.tryParse(mm.group(2)!) ?? 1.0;
      final rate = Money.parseOrNull(mm.group(3));
      final amt = Money.parseOrNull(mm.group(4));
      if (name.length >= 2 &&
          amt != null &&
          amt.isPositive &&
          amt.paise <= 50000000) {
        return BillComponent(
          name: name,
          category: categorizeComponent(name, billType, learned: learned),
          quantity: qty,
          unitPrice: rate,
          amount: amt,
          kind: BillComponentKind.item,
        );
      }
    }

    // 2. Wide 4–7 column GST / Pharmacy tax invoice row:
    // "Amul Gold Milk 1L  0401  2  68.00  64.00  128.00"
    // Strips HSN (4/6/8-digit integer), picks Qty/Rate/Net Amount accurately.
    final gstWide = RegExp(
      r'^(?:\d{1,2}[.)]\s+)?([A-Za-z\u0900-\u097F\u0B80-\u0BFF][A-Za-z0-9\u0900-\u097F\u0B80-\u0BFF .,\-()/&+]{1,42}?)\s+((?:(?:₹|Rs\.?)?\s*[\d,]+(?:\.\d{1,3})?%?\s+){3,6}(?:₹|Rs\.?)?\s*[\d,]+(?:\.\d{1,2})?)(?:\s*/-)?$',
      caseSensitive: false,
    );
    final gm = gstWide.firstMatch(line);
    if (gm != null && _looksLikeValidItemName(gm.group(1)!)) {
      final name = _cleanItemName(gm.group(1)!);
      final tokens = gm
          .group(2)!
          .split(RegExp(r'\s+'))
          .where((t) => t.isNotEmpty)
          .toList();
      final lastAmt = _extractLastAmount(tokens.last);
      if (lastAmt != null &&
          lastAmt.paise >= 100 &&
          lastAmt.paise <= 50000000 &&
          tokens.length >= 4) {
        // Filter out HSN/SAC codes (4/6/8-digit pure integers) and % discount/tax rates
        final valueTokens = tokens
            .sublist(0, tokens.length - 1)
            .where((t) => !t.endsWith('%'))
            .where((t) {
              final clean = t.replaceAll(RegExp(r'[^\d.]'), '');
              if (clean.contains('.')) {
                return true;
              }
              return !(clean.length == 4 || clean.length == 6 || clean.length == 8);
            })
            .toList();
        double qty = 1.0;
        Money? rate;
        for (final vt in valueTokens) {
          final n = double.tryParse(vt.replaceAll(RegExp(r'[^\d.]'), ''));
          if (n == null || n <= 0) {
            continue;
          }
          if (qty == 1.0 && n <= 200 && !vt.contains('.')) {
            qty = n;
          } else {
            final m = Money.parseOrNull(vt);
            if (m != null && m.isPositive && m.paise <= lastAmt.paise * 1.5) {
              final expected = (qty * m.paise).round();
              if ((expected - lastAmt.paise).abs() <=
                  (lastAmt.paise * 0.18).clamp(200, 12000)) {
                rate = m;
                break;
              }
            }
          }
        }
        final unitInfo = _extractUnitInfo(name);
        return BillComponent(
          name: name,
          category: categorizeComponent(name, billType, learned: learned),
          quantity: qty != 1.0 ? qty : (unitInfo.$1 ?? 1.0),
          unit: unitInfo.$2,
          unitPrice: rate,
          amount: lastAmt,
          kind: BillComponentKind.item,
        );
      }
    }

    // 3. Columnar table row: "Item Name   [Qty]   [Rate]   Amount" (2-3 trailing numeric tokens)
    final colPat = RegExp(
      r'^(?:\d{1,2}[.)]\s+)?([A-Za-z\u0900-\u097F\u0B80-\u0BFF][A-Za-z0-9\u0900-\u097F\u0B80-\u0BFF .,\-()/&+]{1,42}?)(?:\s{2,}|\s+)(\d+(?:\.\d{1,3})?)\s+(?:₹|Rs\.?)?\s*([\d,]+(?:\.\d{1,2})?)(?:\s+(?:₹|Rs\.?)?\s*([\d,]+(?:\.\d{1,2})?))?(?:\s*/-)?$',
    );
    final cm = colPat.firstMatch(line);
    if (cm != null) {
      final rawName = cm.group(1)!;
      final n1 = double.tryParse(cm.group(2)!.replaceAll(',', ''));
      final m2 = Money.parseOrNull(cm.group(3));
      final m3 = cm.group(4) != null ? Money.parseOrNull(cm.group(4)) : null;

      if (m2 != null && _looksLikeValidItemName(rawName)) {
        final unitInfo = _extractUnitInfo(rawName);
        if (m3 != null && m3.isPositive && n1 != null && n1 > 0 && n1 <= 500) {
          final expected = (n1 * m2.paise).round();
          if ((expected - m3.paise).abs() <=
              (m3.paise * 0.15).clamp(200, 10000)) {
            return BillComponent(
              name: _cleanItemName(rawName),
              category: categorizeComponent(rawName, billType, learned: learned),
              quantity: n1,
              unit: unitInfo.$2,
              unitPrice: m2,
              amount: m3,
              kind: BillComponentKind.item,
            );
          }
          return BillComponent(
            name: _cleanItemName(rawName),
            category: categorizeComponent(rawName, billType, learned: learned),
            quantity: 1,
            unit: unitInfo.$2,
            amount: m3,
            kind: BillComponentKind.item,
          );
        }

        // 2 numbers: either (Qty, Amount) or (Rate, Amount)
        if (n1 != null &&
            n1 > 0 &&
            n1 <= 99 &&
            !cm.group(2)!.contains('.') &&
            m2.isPositive &&
            m2.paise <= 50000000) {
          return BillComponent(
            name: _cleanItemName(rawName),
            category: categorizeComponent(rawName, billType, learned: learned),
            quantity: unitInfo.$1 ?? n1,
            unit: unitInfo.$2,
            unitPrice: n1 > 1 ? Money((m2.paise / n1).round()) : null,
            amount: m2,
            kind: BillComponentKind.item,
          );
        }
      }
    }

    // 4. Simple "Item Name .... ₹120.00" or "Item Name   120"
    final simplePat = RegExp(
      r'^(?:\d{1,2}[.)]\s+)?([A-Za-z\u0900-\u097F\u0B80-\u0BFF][A-Za-z0-9\u0900-\u097F\u0B80-\u0BFF .,\-()/&+]{1,42}?)(\s{2,}|\s+(?:₹|Rs\.?|INR)\s*|\s+)((?:₹|Rs\.?|INR)?\s*[\d,]+(?:\.\d{1,2})?)(?:\s*/-)?$',
      caseSensitive: false,
    );
    final sm = simplePat.firstMatch(line);
    if (sm != null) {
      final rawName = sm.group(1)!;
      final sep = sm.group(2)!;
      final amtStr = sm.group(3)!;
      final hasExplicitCurrency =
          RegExp(r'(₹|rs|inr)', caseSensitive: false).hasMatch(amtStr);
      final hasDecimals = amtStr.contains('.');
      final hasWideGap = sep.length >= 2;
      if ((hasExplicitCurrency || hasDecimals || hasWideGap) &&
          _looksLikeValidItemName(rawName)) {
        final amt = Money.parseOrNull(amtStr);
        final digits = amtStr.replaceAll(RegExp(r'[^\d]'), '');
        if (digits.length >= 7 && !hasDecimals) {
          return null;
        }
        if (!hasDecimals &&
            !hasExplicitCurrency &&
            amt != null &&
            amt.paise >= 199000 &&
            amt.paise <= 204000) {
          return null;
        }
        if (amt != null && amt.paise >= 100 && amt.paise <= 50000000) {
          final unitInfo = _extractUnitInfo(rawName);
          return BillComponent(
            name: _cleanItemName(rawName),
            category: categorizeComponent(rawName, billType, learned: learned),
            quantity: unitInfo.$1 ?? 1.0,
            unit: unitInfo.$2,
            amount: amt,
            kind: BillComponentKind.item,
          );
        }
      }
    }
    return null;
  }

  static BillComponent? _parseWrappedItem(
    String nameLine,
    String priceLine, {
    required BillType billType,
    required Map<String, String> learned,
  }) {
    // Support leading "2 x Item Name" on line 1 with price on line 2 (Swiggy/Zomato)
    var effectiveName = nameLine;
    double? leadQty;
    final lq = RegExp(r'^(\d{1,2})\s*[xX×]\s+(.+)$').firstMatch(nameLine);
    if (lq != null) {
      leadQty = double.tryParse(lq.group(1)!);
      effectiveName = lq.group(2)!;
    }

    final cleanedName = _cleanItemName(effectiveName);
    if (!_looksLikeValidItemName(cleanedName)) {
      return null;
    }
    final nums = RegExp(r'(?:₹|Rs\.?)?\s*([\d,]+(?:\.\d{1,2})?)',
            caseSensitive: false)
        .allMatches(priceLine)
        .map((m) => m.group(1)!)
        .toList();
    if (nums.isEmpty) {
      return null;
    }
    final amt = Money.parseOrNull(nums.last);
    if (amt == null || !amt.isPositive || amt.paise > 50000000) {
      return null;
    }
    final qty = leadQty ??
        (nums.length >= 2
            ? (double.tryParse(nums.first.replaceAll(',', '')) ?? 1.0)
            : 1.0);
    final unitPrice = nums.length >= 3
        ? Money.parseOrNull(nums[1])
        : (qty > 1 ? Money((amt.paise / qty).round()) : null);
    final unitInfo = _extractUnitInfo(effectiveName);
    return BillComponent(
      name: cleanedName,
      category: categorizeComponent(cleanedName, billType, learned: learned),
      quantity: (qty > 0 && qty <= 500) ? qty : (unitInfo.$1 ?? 1.0),
      unit: unitInfo.$2,
      unitPrice: unitPrice,
      amount: amt,
      kind: BillComponentKind.item,
    );
  }

  static BillComponent? _extractFuelComponent(String text) {
    final vol = RegExp(
      r'(?:volume|qty|litres?|ltrs?)\s*[:\-=]\s*(\d+(?:\.\d{1,3})?)\s*l?',
      caseSensitive: false,
    ).firstMatch(text);
    final rate = RegExp(
      r'(?:rate|price)\s*(?:/\s*l|per\s*l)?\s*[:\-=₹rs.\s]*(\d{2,3}(?:\.\d{1,2})?)',
      caseSensitive: false,
    ).firstMatch(text);
    final amt = RegExp(
      r'(?:sale|fuel\s*amount|amount|total)\s*[:\-=₹rs.\s]*([\d,]+(?:\.\d{1,2})?)',
      caseSensitive: false,
    ).firstMatch(text);
    final product = RegExp(
      r'\b(xp95|power\s*petrol|speed\s*petrol|petrol|diesel|hsd|cng)\b',
      caseSensitive: false,
    ).firstMatch(text)?.group(1) ??
        'Fuel';

    final amount = amt != null ? Money.parseOrNull(amt.group(1)) : null;
    final qty = vol != null ? double.tryParse(vol.group(1)!) : null;
    final unitPrice = rate != null ? Money.parseOrNull(rate.group(1)) : null;

    // Cross-check volume * rate when available (guards against picking grand total on mixed slip)
    Money? fuelAmount = amount;
    if (qty != null && unitPrice != null && unitPrice.isPositive) {
      final computed = Money((qty * unitPrice.paise).round());
      if (fuelAmount == null ||
          (computed.paise - fuelAmount.paise).abs() > 500 &&
              computed.paise < fuelAmount.paise) {
        fuelAmount = computed;
      }
    }

    if (fuelAmount != null && fuelAmount.isPositive) {
      final normalizedName =
          product[0].toUpperCase() + product.substring(1).toLowerCase();
      return BillComponent(
        name: normalizedName,
        category: 'Fuel & Transport',
        quantity: qty ?? 1.0,
        unit: qty != null ? 'L' : '',
        unitPrice: unitPrice,
        amount: fuelAmount,
        kind: BillComponentKind.item,
      );
    }
    return null;
  }

  static void _extractDomainMetadata(
    String text,
    BillType type,
    Map<String, String> out,
  ) {
    if (type == BillType.utility) {
      final units = RegExp(
        r'(?:units?\s*consumed|consumption|total\s*units?|billed\s*units?)\s*[:\-]?\s*(\d+(?:\.\d{1,2})?)\s*(kwh|units?)?',
        caseSensitive: false,
      ).firstMatch(text);
      if (units != null) {
        out['Units'] = '${units.group(1)} ${units.group(2) ?? 'kWh'}'.trim();
      }
      final prevR = RegExp(
        r'(?:prev(?:ious)?\s*(?:meter\s*)?reading)\s*[:\-]?\s*(\d+(?:\.\d{1,2})?)',
        caseSensitive: false,
      ).firstMatch(text);
      final currR = RegExp(
        r'(?:curr(?:ent)?\s*(?:meter\s*)?reading)\s*[:\-]?\s*(\d+(?:\.\d{1,2})?)',
        caseSensitive: false,
      ).firstMatch(text);
      if (prevR != null && currR != null) {
        out['Reading'] = '${prevR.group(1)} → ${currR.group(1)}';
      }
      final consumer = RegExp(
        r'(?:consumer\s*(?:no|id)|ca\s*(?:no|number)|service\s*no|account\s*id)\s*[:\-#]?\s*([A-Z0-9\-]{5,20})',
        caseSensitive: false,
      ).firstMatch(text);
      if (consumer != null) {
        out['Consumer #'] = consumer.group(1)!;
      }
      final due = RegExp(
        r'due\s*date\s*[:\-]?\s*(\d{1,2}[/\-.]\d{1,2}[/\-.]\d{2,4}|\d{1,2}\s+[A-Za-z]{3,9},?\s+\d{2,4})',
        caseSensitive: false,
      ).firstMatch(text);
      if (due != null) {
        out['Due Date'] = due.group(1)!;
      }
    } else if (type == BillType.fuel) {
      final vol = RegExp(
        r'(?:volume|qty|litres?|ltrs?)\s*[:\-=]\s*(\d+(?:\.\d{1,3})?)',
        caseSensitive: false,
      ).firstMatch(text);
      if (vol != null) {
        out['Volume'] = '${vol.group(1)} L';
      }
      final rate = RegExp(
        r'(?:rate|price)\s*(?:/\s*l|per\s*l)?\s*[:\-=₹rs.\s]*(\d{2,3}(?:\.\d{1,2})?)',
        caseSensitive: false,
      ).firstMatch(text);
      if (rate != null) {
        out['Rate'] = '₹${rate.group(1)}/L';
      }
    } else if (type == BillType.hospital) {
      final dr = RegExp(
        r'(?:doctor|dr\.?)\s*[:\-]?\s*([A-Za-z. ]{3,28})',
        caseSensitive: false,
      ).firstMatch(text);
      if (dr != null) {
        out['Doctor'] = dr.group(1)!.trim();
      }
      final uhid = RegExp(
        r'(?:uhid|mrn|patient\s*id)\s*[:\-#]?\s*([A-Z0-9\-]{4,20})',
        caseSensitive: false,
      ).firstMatch(text);
      if (uhid != null) {
        out['Patient ID'] = uhid.group(1)!;
      }
    } else if (type == BillType.travel) {
      final dist = RegExp(r'(\d+(?:\.\d{1,2})?)\s*km\b', caseSensitive: false)
          .firstMatch(text);
      if (dist != null) {
        out['Distance'] = '${dist.group(1)} km';
      }
      final pnr = RegExp(
        r'\bpnr\s*[:\-#]?\s*([A-Z0-9]{6,12})',
        caseSensitive: false,
      ).firstMatch(text);
      if (pnr != null) {
        out['PNR'] = pnr.group(1)!;
      }
    }
  }

  static String _extractInvoiceNumber(String text) {
    final m = RegExp(
      r'(?:inv(?:oice)?\s*(?:no\.?|number|#)|bill\s*(?:no\.?|#)|receipt\s*(?:no\.?|#)|order\s*(?:id|no\.?|#))\s*[:\-#]?\s*([A-Za-z0-9\-/]{3,24})',
      caseSensitive: false,
    ).firstMatch(text);
    return m?.group(1)?.trim() ?? '';
  }

  static (double?, String) _extractUnitInfo(String text) {
    final m = _unitToken.firstMatch(text);
    if (m == null) {
      return (null, '');
    }
    return (double.tryParse(m.group(1)!), m.group(2)!.toLowerCase());
  }

  static bool _looksLikePureItemName(String line) =>
      line.length >= 3 &&
      line.length <= 48 &&
      RegExp(r'[A-Za-z\u0900-\u097F\u0B80-\u0BFF]{2,}').hasMatch(line) &&
      !RegExp(r'[\d,]+\.\d{2}$').hasMatch(line) &&
      !_noiseLine.hasMatch(line);

  static bool _looksLikePriceOnlyRow(String line) => RegExp(
        r'^(?:\d+(?:\.\d{1,2})?\s*[xX*]?\s*)?(?:₹|Rs\.?)?\s*[\d,]+(?:\.\d{1,2})?(?:\s+(?:₹|Rs\.?)?\s*[\d,]+(?:\.\d{1,2})?){0,3}$',
        caseSensitive: false,
      ).hasMatch(line.trim());

  static bool _looksLikeValidItemName(String raw) {
    final t = raw.trim();
    if (t.length < 2) {
      return false;
    }
    if (!RegExp(r'[A-Za-z\u0900-\u097F\u0B80-\u0BFF]{2,}').hasMatch(t)) {
      return false;
    }
    if (RegExp(
      r'^(?:date|time|bill|inv|order|page|cash|card|upi|ref|no\.?|sr|sl|code|qty|rate|mrp|amt|total|sub|tax|gst|cgst|sgst|igst|net|paid|balance|change|pin|road|street|nagar|sector|plot|shop|floor|bangalore|bengaluru|chennai|mumbai|delhi|hyderabad|pune|kolkata|tamil\s*nadu|karnataka|maharashtra|item\s*name|particulars|description)\b',
      caseSensitive: false,
    ).hasMatch(t)) {
      return false;
    }
    if (RegExp(r'\b\d{1,2}[:/]\d{2}\b').hasMatch(t)) {
      return false;
    }
    return true;
  }

  static bool _isDuplicateTax(
    List<BillComponent> existing,
    String label,
    Money amt,
  ) =>
      existing.any((c) =>
          c.kind == BillComponentKind.tax &&
          c.amount == amt &&
          c.name.toLowerCase() == label.toLowerCase());

  static Money? _extractLastAmount(String line) {
    final matches = RegExp(
      r'(?:₹|Rs\.?|INR)?\s*([\d,]+(?:\.\d{1,2})?)',
      caseSensitive: false,
    ).allMatches(line).toList();
    if (matches.isEmpty) {
      return null;
    }
    for (var i = matches.length - 1; i >= 0; i--) {
      final raw = matches[i].group(1)!;
      final end = matches[i].end;
      if (end < line.length && line[end] == '%') {
        continue;
      }
      final parsed = Money.parseOrNull(raw);
      if (parsed != null && parsed.paise > 0 && parsed.paise <= 10000000000) {
        return parsed;
      }
    }
    return null;
  }

  static Money? _extractLastSignedAmount(
    String line, {
    bool allowSmall = false,
  }) {
    final m = RegExp(
      r'([+\-−]?)\s*(?:₹|Rs\.?)?\s*(\d{1,3}(?:,\d{2,3})*(?:\.\d{1,2})|\d+(?:\.\d{1,2})?)\s*$',
    ).firstMatch(line.trim());
    if (m == null) {
      return null;
    }
    final neg = m.group(1) == '-' || m.group(1) == '−';
    final amt = Money.parseOrNull(m.group(2));
    if (amt == null) {
      return null;
    }
    if (!allowSmall && amt.paise == 0) {
      return null;
    }
    return neg ? Money(-amt.paise) : amt;
  }

  static String _cleanItemName(String raw) => raw
      .replaceAll(RegExp(r'\s{2,}'), ' ')
      .replaceAll(RegExp(r'[:\-.,]+$'), '')
      .replaceAll(RegExp(r'^\d{1,2}[.)]\s*'), '')
      .trim();

  static String _cleanLabel(String line, {required String defaultLabel}) {
    final stripped = line
        .replaceAll(
          RegExp(
            r'([+\-−]?\s*(?:₹|Rs\.?|INR)?\s*[\d,]+(?:\.\d{1,2})?\s*)$',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'[:\-=\s]+$'), '')
        .trim();
    if (stripped.length < 2) {
      return defaultLabel;
    }
    return stripped.length > 36 ? stripped.substring(0, 36).trim() : stripped;
  }

  static String _cleanTaxLabel(String line) {
    final m = RegExp(
      r'\b(CGST|SGST|IGST|UTGST|GST|CESS|VAT|Electricity\s*Duty|Service\s*Tax)\b',
      caseSensitive: false,
    ).firstMatch(line);
    if (m != null) {
      final rate = _taxRateToken.firstMatch(line);
      final base = m.group(1)!.toUpperCase();
      return rate != null ? '$base @ ${rate.group(1)}%' : base;
    }
    return _cleanLabel(line, defaultLabel: 'Tax');
  }
}
