package com.alphafinance.facade;

import com.alphafinance.bridge.AlphaKotlinBridge;

public final class AlphaAiFacade {
    private AlphaAiFacade() {}

    public static String normalizeMerchantKey(String raw) {
        return AlphaKotlinBridge.normalizeMerchantKey(raw);
    }

    public static String detectTransactionKind(String text, boolean isCredit) {
        return AlphaKotlinBridge.detectTransactionKind(text, isCredit);
    }

    public static String categorizeJson(String merchantOrDescription, boolean isIncome, String learnedMappingsJson) {
        return AlphaKotlinBridge.categorizeJson(merchantOrDescription, isIncome, learnedMappingsJson);
    }

    public static String detectAnomaliesJson(String expensesJson) {
        return AlphaKotlinBridge.detectAnomaliesJson(expensesJson);
    }

    public static String detectRecurringJson(String expensesJson, String referenceDateIso) {
        return AlphaKotlinBridge.detectRecurringJson(expensesJson, referenceDateIso);
    }
}
