package com.alphafinance.facade;

import com.alphafinance.bridge.AlphaKotlinBridge;

public final class AlphaCommonFacade {
    private AlphaCommonFacade() {}

    public static String formatInr(long paise, boolean showDecimals, boolean showSign, boolean masked, String symbol) {
        return AlphaKotlinBridge.formatInr(paise, showDecimals, showSign, masked, symbol);
    }

    public static String formatInrCompact(long paise, boolean masked, String symbol) {
        return AlphaKotlinBridge.formatInrCompact(paise, masked, symbol);
    }

    public static String groupIndianDigits(String digits) {
        return AlphaKotlinBridge.groupIndianDigits(digits);
    }

    public static String parseMoneyPaise(String raw) {
        return AlphaKotlinBridge.parseMoneyPaise(raw);
    }

    public static double moneyPercentageOf(long paise, long totalPaise) {
        return AlphaKotlinBridge.moneyPercentageOf(paise, totalPaise);
    }

    public static boolean passesLuhn(String digits) {
        return AlphaKotlinBridge.passesLuhn(digits);
    }

    public static boolean containsBlockedCredential(String input) {
        return AlphaKotlinBridge.containsBlockedCredential(input);
    }

    public static String inspectAndRedactJson(String input) {
        return AlphaKotlinBridge.inspectAndRedactJson(input);
    }

    public static String fyLabel(int startYear) {
        return AlphaKotlinBridge.fyLabel(startYear);
    }

    public static int fyStartYear(int year, int month, int startMonth) {
        return AlphaKotlinBridge.fyStartYear(year, month, startMonth);
    }

    public static int fyQuarter(int year, int month, int startYear, int startMonth) {
        return AlphaKotlinBridge.fyQuarter(year, month, startYear, startMonth);
    }

    public static String fyForEpochMillis(long epochMillis) {
        return AlphaKotlinBridge.fyForEpochMillis(epochMillis);
    }

    public static String formatDisplayDate(long epochMillis) {
        return AlphaKotlinBridge.formatDisplayDate(epochMillis);
    }

    public static String formatShortDate(long epochMillis) {
        return AlphaKotlinBridge.formatShortDate(epochMillis);
    }

    public static String formatMonthYear(long epochMillis) {
        return AlphaKotlinBridge.formatMonthYear(epochMillis);
    }

    public static String monthName(int month) {
        return AlphaKotlinBridge.monthName(month);
    }

    public static long localDateStartMillis(int year, int month, int day) {
        return AlphaKotlinBridge.localDateStartMillis(year, month, day);
    }

    public static long localDateEndMillis(int year, int month, int day) {
        return AlphaKotlinBridge.localDateEndMillis(year, month, day);
    }

    public static long pinLockoutDurationMillis(int failedAttempts) {
        return AlphaKotlinBridge.pinLockoutDurationMillis(failedAttempts);
    }
}
