package com.alphafinance.facade;

import com.alphafinance.bridge.AlphaKotlinBridge;

public final class AlphaExportFacade {
    private AlphaExportFacade() {}

    public static String exportTransactionsCsv(String entriesJson, String memberNamesJson) {
        return AlphaKotlinBridge.exportTransactionsCsv(entriesJson, memberNamesJson);
    }

    public static String exportReportPdf(
        String workspaceName,
        String periodLabel,
        String summaryJson,
        String accountBalancesJson,
        String entriesJson,
        String memberNamesJson
    ) {
        return AlphaKotlinBridge.exportReportPdf(
            workspaceName, periodLabel, summaryJson, accountBalancesJson, entriesJson, memberNamesJson
        );
    }

    public static String exportReportXlsxXmlJson(
        String workspaceName,
        String periodLabel,
        String summaryJson,
        String accountBalancesJson,
        String entriesJson,
        String memberNamesJson
    ) {
        return AlphaKotlinBridge.exportReportXlsxXmlJson(
            workspaceName, periodLabel, summaryJson, accountBalancesJson, entriesJson, memberNamesJson
        );
    }
}
