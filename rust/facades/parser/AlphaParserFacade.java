package com.alphafinance.facade;

import com.alphafinance.bridge.AlphaKotlinBridge;

public final class AlphaParserFacade {
    private AlphaParserFacade() {}

    public static double merchantSimilarity(String a, String b) {
        return AlphaKotlinBridge.merchantSimilarity(a, b);
    }

    public static String detectOcrSource(String text) {
        return AlphaKotlinBridge.detectOcrSource(text);
    }

    public static String parseIndianDate(String raw) {
        return AlphaKotlinBridge.parseIndianDate(raw);
    }

    public static String extractFirstIndianDate(String text) {
        return AlphaKotlinBridge.extractFirstIndianDate(text);
    }

    public static String parseCsvRowsJson(String csv) {
        return AlphaKotlinBridge.parseCsvRowsJson(csv);
    }

    public static String parseCsvStatementJson(String csv, String sourceName, String learnedMappingsJson) {
        return AlphaKotlinBridge.parseCsvStatementJson(csv, sourceName, learnedMappingsJson);
    }

    public static String parseUpiReceiptOcrJson(
        String rawText,
        String sourceHint,
        String learnedMappingsJson,
        String fallbackDateIso
    ) {
        return AlphaKotlinBridge.parseUpiReceiptOcrJson(rawText, sourceHint, learnedMappingsJson, fallbackDateIso);
    }

    public static String reconcileAgainstLedgerJson(String candidatesJson, String existingEntriesJson) {
        return AlphaKotlinBridge.reconcileAgainstLedgerJson(candidatesJson, existingEntriesJson);
    }
}
