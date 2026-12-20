package com.alphafinance.core.common

import kotlinx.serialization.Serializable

@Serializable
enum class AccountGroup {
    ASSET,
    LIABILITY,
    INCOME,
    EXPENSE,
    EQUITY
}

@Serializable
enum class AccountType(val group: AccountGroup, val displayName: String, val isCashEquivalent: Boolean = false) {
    BANK_SAVINGS(AccountGroup.ASSET, "Savings Bank", isCashEquivalent = true),
    BANK_CURRENT(AccountGroup.ASSET, "Current Bank", isCashEquivalent = true),
    CASH_IN_HAND(AccountGroup.ASSET, "Cash in Hand", isCashEquivalent = true),
    UPI_WALLET(AccountGroup.ASSET, "UPI / Wallet", isCashEquivalent = true),
    INVESTMENT(AccountGroup.ASSET, "Investment"),
    FIXED_DEPOSIT(AccountGroup.ASSET, "Fixed Deposit"),
    EPF_PPF(AccountGroup.ASSET, "EPF / PPF"),
    GOLD_SILVER(AccountGroup.ASSET, "Gold / Silver"),
    RECEIVABLE(AccountGroup.ASSET, "Money Lent"),
    OTHER_ASSET(AccountGroup.ASSET, "Other Asset"),
    CREDIT_CARD(AccountGroup.LIABILITY, "Credit Card"),
    LOAN(AccountGroup.LIABILITY, "Loan / EMI"),
    PAYABLE(AccountGroup.LIABILITY, "Money Borrowed"),
    INCOME_CATEGORY(AccountGroup.INCOME, "Income"),
    EXPENSE_CATEGORY(AccountGroup.EXPENSE, "Expense"),
    OPENING_EQUITY(AccountGroup.EQUITY, "Opening Equity")
}

@Serializable
enum class TransactionKind(val displayName: String) {
    EXPENSE("Expense"),
    INCOME("Income"),
    TRANSFER("Internal Transfer"),
    CASH_WITHDRAWAL("ATM Withdrawal"),
    CASH_DEPOSIT("Cash Deposit"),
    CREDIT_CARD_PAYMENT("Card Bill Payment"),
    REFUND("Refund"),
    REVERSAL("Reversal"),
    OPENING_BALANCE("Opening Balance"),
    LOAN_GIVEN("Money Lent"),
    LOAN_RECEIVED("Loan Repaid"),
    BORROWED("Money Borrowed"),
    DEBT_REPAYMENT("Debt Repayment"),
    INVESTMENT_BUY("Investment Buy"),
    INVESTMENT_SELL("Investment Sell")
}

@Serializable
enum class PaymentMethod(val displayName: String) {
    UPI("UPI"),
    CASH("Cash"),
    CARD_CREDIT("Credit Card"),
    CARD_DEBIT("Debit Card"),
    NET_BANKING("Net Banking"),
    NEFT("NEFT"),
    IMPS("IMPS"),
    RTGS("RTGS"),
    AUTO_DEBIT("Auto Debit / NACH"),
    CHEQUE("Cheque"),
    WALLET("Wallet"),
    OTHER("Other")
}

@Serializable
enum class WorkspaceType(val displayName: String) {
    PERSONAL("Personal"),
    FAMILY("Family")
}

@Serializable
enum class WorkspaceRole(
    val displayName: String,
    val canEditTransactions: Boolean,
    val canManageBudgets: Boolean,
    val canManageMembers: Boolean,
    val canExport: Boolean
) {
    OWNER("Owner", true, true, true, true),
    ADMIN("Admin", true, true, true, true),
    EDITOR("Editor", true, true, false, true),
    VIEWER("Viewer", false, false, false, false)
}

@Serializable
enum class ImportSource(val displayName: String) {
    MANUAL("Manual"),
    CSV("Bank CSV"),
    EXCEL_XLSX("Excel Statement"),
    PDF("PDF Statement"),
    GPAY_SCREENSHOT("Google Pay"),
    PHONEPE_SCREENSHOT("PhonePe"),
    PAYTM_SCREENSHOT("Paytm"),
    BILL_PHOTO("Bill / Receipt Photo"),
    SMS_TEXT("SMS / Alert Text")
}

@Serializable
enum class ReconciliationStatus(val displayName: String) {
    PENDING("Pending"),
    RECONCILED("Reconciled"),
    UNCERTAIN("Needs Review"),
    DUPLICATE_FLAGGED("Possible Duplicate")
}

@Serializable
enum class BudgetPeriod(val displayName: String) {
    DAILY("Daily"),
    WEEKLY("Weekly"),
    MONTHLY("Monthly"),
    ANNUAL("Annual")
}

@Serializable
enum class BillCategory(val displayName: String) {
    SUBSCRIPTION("Subscription"),
    RENT("Rent"),
    ELECTRICITY("Electricity"),
    WATER_GAS("Water / Gas"),
    INTERNET_MOBILE("Internet / Mobile"),
    EMI("EMI"),
    LOAN("Loan"),
    INSURANCE("Insurance"),
    CREDIT_CARD_DUE("Credit Card Due"),
    MONEY_LENT("Money Lent"),
    MONEY_BORROWED("Money Borrowed"),
    OTHER("Other")
}

@Serializable
enum class RecurrenceFrequency(val displayName: String, val approximateDays: Int) {
    DAILY("Daily", 1),
    WEEKLY("Weekly", 7),
    MONTHLY("Monthly", 30),
    QUARTERLY("Quarterly", 91),
    ANNUAL("Annual", 365)
}

@Serializable
enum class InvestmentType(val displayName: String) {
    GOLD("Gold"),
    SILVER("Silver"),
    STOCK("Stocks"),
    ETF("ETF"),
    MUTUAL_FUND("Mutual Funds"),
    FIXED_DEPOSIT("Fixed Deposit"),
    EPF("EPF"),
    PPF("PPF"),
    NPS("NPS"),
    BOND("Bonds / SGB"),
    REAL_ESTATE("Real Estate"),
    OTHER("Other Asset")
}

@Serializable
enum class SyncState {
    LOCAL_ONLY,
    PENDING_UPLOAD,
    SYNCED,
    CONFLICT
}

object StandardCategories {
    val EXPENSE_CATEGORIES = listOf(
        "Groceries",
        "Food & Dining",
        "Fuel & Transport",
        "Rent & Housing",
        "Utilities & Bills",
        "Healthcare",
        "Shopping",
        "Entertainment",
        "Education",
        "Travel",
        "Insurance",
        "Subscriptions",
        "Personal Care",
        "Family & Kids",
        "EMI & Interest",
        "Taxes & Fees",
        "Gifts & Charity",
        "Miscellaneous"
    )

    val INCOME_CATEGORIES = listOf(
        "Salary",
        "Business Income",
        "Freelance",
        "Interest",
        "Dividends",
        "Rental Income",
        "Cashback & Rewards",
        "Gift Received",
        "Refund",
        "Other Income"
    )
}
