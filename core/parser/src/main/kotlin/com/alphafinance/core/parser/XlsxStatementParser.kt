package com.alphafinance.core.parser

import com.alphafinance.core.common.ImportSource
import org.w3c.dom.Element
import org.w3c.dom.NodeList
import java.io.ByteArrayInputStream
import java.io.InputStream
import java.util.zip.ZipInputStream
import javax.xml.parsers.DocumentBuilderFactory

/**
 * Pure-Kotlin OpenXML (.xlsx) bank statement parser using ZipInputStream + DOM XML.
 * Zero Apache POI dependency — tiny APK footprint, fast execution, fully offline.
 */
object XlsxStatementParser {

    fun parse(
        inputStream: InputStream,
        learnedMappings: Map<String, String> = emptyMap()
    ): DocumentParseResult {
        val entries = mutableMapOf<String, ByteArray>()
        ZipInputStream(inputStream).use { zip ->
            var entry = zip.nextEntry
            while (entry != null) {
                if (!entry.isDirectory && (
                        entry.name == "xl/sharedStrings.xml" ||
                            (entry.name.startsWith("xl/worksheets/sheet") && entry.name.endsWith(".xml"))
                        )
                ) {
                    entries[entry.name] = zip.readBytes()
                }
                entry = zip.nextEntry
            }
        }

        val sheetEntry = entries.entries
            .filter { it.key.startsWith("xl/worksheets/sheet") }
            .minByOrNull { it.key }
            ?: return DocumentParseResult(
                source = ImportSource.EXCEL_XLSX,
                transactions = emptyList(),
                warnings = listOf("No worksheet found inside .xlsx archive.")
            )

        val sharedStrings = entries["xl/sharedStrings.xml"]?.let(::parseSharedStrings).orEmpty()
        val rows = parseWorksheetRows(sheetEntry.value, sharedStrings)
        return CsvStatementParser.parseTabularRows(
            rows = rows,
            source = ImportSource.EXCEL_XLSX,
            learnedMappings = learnedMappings
        )
    }

    private fun parseSharedStrings(xmlBytes: ByteArray): List<String> {
        val doc = newSafeDocumentBuilder().parse(ByteArrayInputStream(xmlBytes))
        val siNodes = doc.getElementsByTagName("si")
        val list = ArrayList<String>(siNodes.length)
        for (i in 0 until siNodes.length) {
            val el = siNodes.item(i) as? Element ?: continue
            val tNodes = el.getElementsByTagName("t")
            val sb = StringBuilder()
            for (j in 0 until tNodes.length) {
                sb.append(tNodes.item(j).textContent.orEmpty())
            }
            list.add(sb.toString())
        }
        return list
    }

    private fun parseWorksheetRows(xmlBytes: ByteArray, sharedStrings: List<String>): List<List<String>> {
        val doc = newSafeDocumentBuilder().parse(ByteArrayInputStream(xmlBytes))
        val rowNodes: NodeList = doc.getElementsByTagName("row")
        val rows = ArrayList<List<String>>(rowNodes.length)

        for (i in 0 until rowNodes.length) {
            val rowEl = rowNodes.item(i) as? Element ?: continue
            val cellNodes = rowEl.getElementsByTagName("c")
            val cellMap = mutableMapOf<Int, String>()
            var maxCol = -1
            for (j in 0 until cellNodes.length) {
                val cell = cellNodes.item(j) as? Element ?: continue
                val ref = cell.getAttribute("r")
                val colIdx = columnRefToIndex(ref).takeIf { it >= 0 } ?: j
                val type = cell.getAttribute("t")
                val value = when (type) {
                    "s" -> {
                        val idx = cell.getElementsByTagName("v").item(0)?.textContent?.toIntOrNull()
                        if (idx != null && idx in sharedStrings.indices) sharedStrings[idx] else ""
                    }
                    "inlineStr" -> {
                        cell.getElementsByTagName("t").item(0)?.textContent.orEmpty()
                    }
                    "str" -> cell.getElementsByTagName("v").item(0)?.textContent.orEmpty()
                    else -> cell.getElementsByTagName("v").item(0)?.textContent.orEmpty()
                }.trim()
                cellMap[colIdx] = value
                if (colIdx > maxCol) maxCol = colIdx
            }
            if (maxCol >= 0) {
                val rowList = (0..maxCol).map { cellMap[it].orEmpty() }
                if (rowList.any { it.isNotEmpty() }) rows.add(rowList)
            }
        }
        return rows
    }

    private fun columnRefToIndex(ref: String): Int {
        val letters = ref.takeWhile { it.isLetter() }.uppercase()
        if (letters.isEmpty()) return -1
        var index = 0
        for (ch in letters) {
            index = index * 26 + (ch - 'A' + 1)
        }
        return index - 1
    }

    /**
     * Configures XML parser with XXE protections disabled (cybersecurity best practice).
     */
    private fun newSafeDocumentBuilder() = DocumentBuilderFactory.newInstance().apply {
        isNamespaceAware = false
        try {
            setFeature("http://apache.org/xml/features/disallow-doctype-decl", true)
            setFeature("http://xml.org/sax/features/external-general-entities", false)
            setFeature("http://xml.org/sax/features/external-parameter-entities", false)
        } catch (_: Exception) {
            // Android DOM implementations may ignore unsupported Xerces features
        }
    }.newDocumentBuilder()
}
