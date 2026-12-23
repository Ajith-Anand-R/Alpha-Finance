package com.alphafinance.facade;

import com.alphafinance.bridge.AlphaKotlinBridge;

public final class AlphaLedgerFacade {
    private AlphaLedgerFacade() {}

    public static String computeAuditHash(
        String previousHash,
        String entryId,
        String action,
        String actorMemberId,
        String summary,
        long timestampMillis
    ) {
        return AlphaKotlinBridge.computeAuditHash(previousHash, entryId, action, actorMemberId, summary, timestampMillis);
    }

    public static String computeEntryFingerprint(
        long timestampMillis,
        long amountPaise,
        String merchant,
        String referenceId
    ) {
        return AlphaKotlinBridge.computeEntryFingerprint(timestampMillis, amountPaise, merchant, referenceId);
    }

    public static boolean verifyAuditChainJson(String recordsJson) {
        return AlphaKotlinBridge.verifyAuditChainJson(recordsJson);
    }

    public static boolean validateEntryJson(String entryJson) {
        return AlphaKotlinBridge.validateEntryJson(entryJson);
    }

    public static String computeAccountBalancesJson(String accountsJson, String entriesJson) {
        return AlphaKotlinBridge.computeAccountBalancesJson(accountsJson, entriesJson);
    }

    public static String summarizeLedgerJson(
        String accountsJson,
        String entriesJson,
        long periodStartMillis,
        long periodEndMillis
    ) {
        return AlphaKotlinBridge.summarizeLedgerJson(accountsJson, entriesJson, periodStartMillis, periodEndMillis);
    }
}
