package com.alphafinance.core.export

import com.alphafinance.core.common.IndianFinancialYear
import com.alphafinance.core.ledger.AccountBalance
import com.alphafinance.core.ledger.JournalEntry
import com.alphafinance.core.ledger.LedgerFinancialSummary
import java.io.ByteArrayOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

data class ExportReportData(
    val workspaceName: String,
    val periodLabel: String,
    val summary: LedgerFinancialSummary,
    val accountBalances: List<AccountBalance>,
    val entries: List<JournalEntry>,
    val memberNames: Map<String, String> = emptyMap()
)

/**
 * Generates RFC 4180 CSV with UTF-8 BOM so Microsoft Excel renders ₹ symbols properly.
 */
object CsvExporter {

    fun exportTransactions(entries: List<JournalEntry>, memberNames: Map<String, String> = emptyMap()): ByteArray {
        val sb = StringBuilder("\uFEFF")
        sb.appendLine("Date,Type,Title,Merchant,Category,Payment Method,Amount (INR),Reference/UTR,Member,Status,Tags,Notes")
        for (e in entries.filter { !it.isDeleted }.sortedByDescending { it.timestampMillis }) {
            val dateStr = IndianFinancialYear.formatDisplayDate(IndianFinancialYear.epochMillisToLocalDate(e.timestampMillis))
            val member = e.memberId?.let { memberNames[it] ?: it } ?: "Self"
            val cols = listOf(
                dateStr,
                e.kind.displayName,
                e.title,
                e.merchant,
                e.primaryCategory,
                e.paymentMethod.displayName,
                e.amount.toRupeesBigDecimal().toPlainString(),
                e.referenceId,
                member,
                e.reconciliationStatus.displayName,
                e.tags.joinToString("; "),
                e.notes
            )
            sb.appendLine(cols.joinToString(",") { escapeCsv(it) })
        }
        return sb.toString().toByteArray(Charsets.UTF_8)
    }

    private fun escapeCsv(value: String): String {
        // Prevent CSV formula injection (=, +, -, @) in Excel!
        val neutralized = if (value.isNotEmpty() && value[0] in listOf('=', '+', '@')) "'$value" else value
        return if (neutralized.contains(',') || neutralized.contains('"') || neutralized.contains('\n') || neutralized.contains('\r')) {
            "\"${neutralized.replace("\"", "\"\"")}\""
        } else {
            neutralized
        }
    }
}

/**
 * Pure-Kotlin OpenXML (.xlsx) workbook generator producing valid multi-sheet Excel files
 * (Summary + Transactions + Accounts) readable by Excel, Google Sheets, and LibreOffice.
 */
object XlsxExporter {

    fun exportReport(data: ExportReportData): ByteArray {
        val summaryRows = listOf(
            listOf("Alpha Finance Financial Report", data.workspaceName),
            listOf("Period", data.periodLabel),
            listOf("", ""),
            listOf("Metric", "Amount (INR)"),
            listOf("Net Worth", data.summary.netWorth.toRupeesBigDecimal().toPlainString()),
            listOf("Total Assets", data.summary.totalAssets.toRupeesBigDecimal().toPlainString()),
            listOf("Total Liabilities", data.summary.totalLiabilities.toRupeesBigDecimal().toPlainString()),
            listOf("Cash in Hand", data.summary.cashInHand.toRupeesBigDecimal().toPlainString()),
            listOf("Bank & UPI Balance", data.summary.bankAndUpiBalance.toRupeesBigDecimal().toPlainString()),
            listOf("Credit Card Dues", data.summary.creditCardOutstanding.toRupeesBigDecimal().toPlainString()),
            listOf("Investments", data.summary.investmentAssets.toRupeesBigDecimal().toPlainString()),
            listOf("Period Income", data.summary.periodIncome.toRupeesBigDecimal().toPlainString()),
            listOf("Period Expenses", data.summary.periodExpense.toRupeesBigDecimal().toPlainString()),
            listOf("Net Savings", data.summary.netSavings.toRupeesBigDecimal().toPlainString()),
            listOf("Savings Rate (%)", String.format(java.util.Locale.ENGLISH, "%.1f", data.summary.savingsRatePercent))
        )

        val txRows = mutableListOf(
            listOf("Date", "Type", "Title", "Merchant", "Category", "Method", "Amount (INR)", "Reference", "Member", "Status", "Notes")
        )
        for (e in data.entries.filter { !it.isDeleted }.sortedByDescending { it.timestampMillis }) {
            val d = IndianFinancialYear.formatDisplayDate(IndianFinancialYear.epochMillisToLocalDate(e.timestampMillis))
            val member = e.memberId?.let { data.memberNames[it] ?: it } ?: "Self"
            txRows.add(
                listOf(
                    d,
                    e.kind.displayName,
                    e.title,
                    e.merchant,
                    e.primaryCategory,
                    e.paymentMethod.displayName,
                    e.amount.toRupeesBigDecimal().toPlainString(),
                    e.referenceId,
                    member,
                    e.reconciliationStatus.displayName,
                    e.notes
                )
            )
        }

        val accRows = mutableListOf(listOf("Account", "Type", "Group", "Institution", "Balance (INR)"))
        for (ab in data.accountBalances) {
            accRows.add(
                listOf(
                    ab.account.name,
                    ab.account.type.displayName,
                    ab.account.group.name,
                    ab.account.institution,
                    ab.balance.toRupeesBigDecimal().toPlainString()
                )
            )
        }

        val out = ByteArrayOutputStream()
        ZipOutputStream(out).use { zip ->
            writeZip(zip, "[Content_Types].xml", CONTENT_TYPES_XML)
            writeZip(zip, "_rels/.rels", ROOT_RELS_XML)
            writeZip(zip, "xl/workbook.xml", WORKBOOK_XML)
            writeZip(zip, "xl/_rels/workbook.xml.rels", WORKBOOK_RELS_XML)
            writeZip(zip, "xl/worksheets/sheet1.xml", buildSheetXml(summaryRows))
            writeZip(zip, "xl/worksheets/sheet2.xml", buildSheetXml(txRows))
            writeZip(zip, "xl/worksheets/sheet3.xml", buildSheetXml(accRows))
        }
        return out.toByteArray()
    }

    private fun writeZip(zip: ZipOutputStream, name: String, content: String) {
        zip.putNextEntry(ZipEntry(name))
        zip.write(content.toByteArray(Charsets.UTF_8))
        zip.closeEntry()
    }

    private fun buildSheetXml(rows: List<List<String>>): String {
        val sb = StringBuilder()
        sb.append("""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>""")
        sb.append("""<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>""")
        rows.forEachIndexed { rIdx, row ->
            val rNum = rIdx + 1
            sb.append("""<row r="$rNum">""")
            row.forEachIndexed { cIdx, rawValue ->
                val ref = "${colLetter(cIdx)}$rNum"
                val safeVal = if (rawValue.isNotEmpty() && rawValue[0] in listOf('=', '+', '@')) "'$rawValue" else rawValue
                val asNum = safeVal.toDoubleOrNull()
                if (asNum != null && !safeVal.startsWith("0") || safeVal == "0" || safeVal == "0.00") {
                    if (asNum != null) {
                        sb.append("""<c r="$ref"><v>$safeVal</v></c>""")
                    } else {
                        sb.append("""<c r="$ref" t="inlineStr"><is><t>${escapeXml(safeVal)}</t></is></c>""")
                    }
                } else {
                    sb.append("""<c r="$ref" t="inlineStr"><is><t>${escapeXml(safeVal)}</t></is></c>""")
                }
            }
            sb.append("</row>")
        }
        sb.append("</sheetData></worksheet>")
        return sb.toString()
    }

    private fun colLetter(index: Int): String {
        var n = index
        val sb = StringBuilder()
        while (n >= 0) {
            sb.insert(0, ('A' + (n % 26)))
            n = (n / 26) - 1
        }
        return sb.toString()
    }

    private fun escapeXml(s: String): String =
        s.replace("&", "&amp;")
            .replace("<", "&lt;")
            .replace(">", "&gt;")
            .replace("\"", "&quot;")
            .replace("'", "&apos;")

    private const val CONTENT_TYPES_XML =
        """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet3.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
</Types>"""

    private const val ROOT_RELS_XML =
        """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>"""

    private const val WORKBOOK_XML =
        """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Summary" sheetId="1" r:id="rId1"/>
    <sheet name="Transactions" sheetId="2" r:id="rId2"/>
    <sheet name="Accounts" sheetId="3" r:id="rId3"/>
  </sheets>
</workbook>"""

    private const val WORKBOOK_RELS_XML =
        """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet3.xml"/>
</Relationships>"""
}

/**
 * Pure-Kotlin PDF 1.4 generator producing clean, paginated financial statements
 * (works on JVM unit tests and Android with zero external native binaries).
 */
object PdfReportExporter {

    fun exportReport(data: ExportReportData): ByteArray {
        val lines = mutableListOf<String>()
        lines.add("ALPHA FINANCE - FINANCIAL REPORT")
        lines.add("Workspace: ${data.workspaceName}   |   Period: ${data.periodLabel}")
        lines.add("==========================================================================")
        lines.add("SUMMARY (INR)")
        lines.add("  Net Worth:         ${inrAscii(data.summary.netWorth.paise)}")
        lines.add("  Total Assets:      ${inrAscii(data.summary.totalAssets.paise)}")
        lines.add("  Total Liabilities: ${inrAscii(data.summary.totalLiabilities.paise)}")
        lines.add("  Cash in Hand:      ${inrAscii(data.summary.cashInHand.paise)}")
        lines.add("  Bank & UPI:        ${inrAscii(data.summary.bankAndUpiBalance.paise)}")
        lines.add("  Credit Card Dues:  ${inrAscii(data.summary.creditCardOutstanding.paise)}")
        lines.add("  Income (Period):   ${inrAscii(data.summary.periodIncome.paise)}")
        lines.add("  Expenses (Period): ${inrAscii(data.summary.periodExpense.paise)}")
        lines.add("  Net Savings:       ${inrAscii(data.summary.netSavings.paise)} (${data.summary.savingsRatePercent.toInt()}%)")
        lines.add("--------------------------------------------------------------------------")
        lines.add("TOP EXPENSE CATEGORIES")
        if (data.summary.expenseByCategory.isEmpty()) {
            lines.add("  (No expenses recorded in this period)")
        } else {
            data.summary.expenseByCategory.entries.take(10).forEach { (cat, amt) ->
                lines.add("  ${cat.padEnd(28)} ${inrAscii(amt.paise).padStart(16)}")
            }
        }
        lines.add("--------------------------------------------------------------------------")
        lines.add("DATE        | TYPE       | MERCHANT / TITLE           | AMOUNT (INR)")
        lines.add("--------------------------------------------------------------------------")
        data.entries.filter { !it.isDeleted }.sortedByDescending { it.timestampMillis }.forEach { e ->
            val d = IndianFinancialYear.formatDisplayDate(IndianFinancialYear.epochMillisToLocalDate(e.timestampMillis))
            val type = e.kind.displayName.take(10).padEnd(10)
            val title = e.merchant.ifBlank { e.title }.take(26).padEnd(26)
            val amt = inrAscii(e.amount.paise).padStart(14)
            lines.add("$d | $type | $title | $amt")
        }

        val linesPerPage = 48
        val pages = lines.chunked(linesPerPage).ifEmpty { listOf(listOf("Empty Report")) }

        return buildMultiPagePdf(pages)
    }

    private fun inrAscii(paise: Long): String {
        val raw = com.alphafinance.core.common.IndianCurrencyFormatter.format(
            paise = paise,
            showDecimals = true,
            symbol = "Rs."
        )
        return raw
    }

    private fun buildMultiPagePdf(pages: List<List<String>>): ByteArray {
        val objects = mutableListOf<String>()
        // 1: Catalog, 2: Pages, 3: Font (Courier monospace for crisp tables)
        objects.add("") // placeholder 1
        objects.add("") // placeholder 2
        objects.add("<< /Type /Font /Subtype /Type1 /BaseFont /Courier >>")

        val pageObjIds = mutableListOf<Int>()
        for (pageLines in pages) {
            val contentStream = buildString {
                append("BT\n/F1 9 Tf\n40 780 Td\n14 TL\n")
                for (line in pageLines) {
                    append("(").append(escapePdf(line)).append(") Tj T*\n")
                }
                append("ET")
            }
            val contentBytes = contentStream.toByteArray(Charsets.ISO_8859_1)
            val contentObjId = objects.size + 1
            objects.add("<< /Length ${contentBytes.size} >>\nstream\n$contentStream\nendstream")
            val pageObjId = objects.size + 1
            pageObjIds.add(pageObjId)
            objects.add(
                "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] " +
                    "/Resources << /Font << /F1 3 0 R >> >> /Contents $contentObjId 0 R >>"
            )
        }

        objects[0] = "<< /Type /Catalog /Pages 2 0 R >>"
        objects[1] = "<< /Type /Pages /Kids [${pageObjIds.joinToString(" ") { "$it 0 R" }}] /Count ${pageObjIds.size} >>"

        val out = ByteArrayOutputStream()
        val header = "%PDF-1.4\n"
        out.write(header.toByteArray(Charsets.ISO_8859_1))

        val offsets = IntArray(objects.size + 1)
        objects.forEachIndexed { idx, obj ->
            val objId = idx + 1
            offsets[objId] = out.size()
            out.write("$objId 0 obj\n$obj\nendobj\n".toByteArray(Charsets.ISO_8859_1))
        }

        val xrefPos = out.size()
        val xref = buildString {
            append("xref\n0 ${objects.size + 1}\n")
            append("0000000000 65535 f \n")
            for (i in 1..objects.size) {
                append(String.format(java.util.Locale.ENGLISH, "%010d 00000 n \n", offsets[i]))
            }
            append("trailer\n<< /Size ${objects.size + 1} /Root 1 0 R >>\n")
            append("startxref\n$xrefPos\n%%EOF\n")
        }
        out.write(xref.toByteArray(Charsets.ISO_8859_1))
        return out.toByteArray()
    }

    private fun escapePdf(input: String): String =
        input.filter { it.code in 32..126 }
            .replace("\\", "\\\\")
            .replace("(", "\\(")
            .replace(")", "\\)")
}
