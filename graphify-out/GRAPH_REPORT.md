# Graph Report - Alpha Finance  (2026-12-20)

## Corpus Check
- 149 files · ~156,276 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 33 file(s) not represented in the graph (top: .xml 16, (none) 5, .pro 4)

## Summary
- 3066 nodes · 6083 edges · 161 communities (80 shown, 81 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 34 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Flutter Drift Generated Schema
- Flutter AppDatabase & Indices
- AssistantScreen.kt
- Flutter App Controller State
- Flutter Double-Entry Ledger Engine
- Android AlphaRepository Data Layer
- Flutter Home & Insights Screens
- Flutter Finance Repository
- Flutter Statement Parser
- Android Room DAO & Backup
- Flutter AI Intelligence Service
- Core Kotlin Exporters (CSV/Reports)
- Flutter App Entry & Lock Flow
- Core Kotlin Spending Intelligence
- Core Kotlin Double-Entry (Compiled Copy)
- Core Kotlin Double-Entry Ledger
- Android App & Background Workers
- Flutter Security & Biometrics Service
- privacyMaskedProvider
- Flutter pubspec Dependencies
- Flutter Unit & Audit Tests
- KeystoreCryptoManager.kt
- Android ViewModel State Bundles
- nl_tx_parser.dart
- import_screen.dart
- LedgerScreen.kt
- domain.dart
- InsightsScreen.kt
- app_database.g.dart
- vault_service.dart
- MainActivity.kt
- alpha_finance_ci.yml
- auth_screen.dart
- AiIntelligenceTest.kt
- money.dart
- privacy_engine.dart
- supabase_service.dart
- OnDeviceOcrEngine.kt
- SecurePrefsStore
- AuthenticationCallback
- AlphaWidget.kt
- ImportScreen.kt
- splitwise_engine.dart
- MainActivity.kt
- DomainEnums.kt
- DomainEnums.kt
- DomainEnums.kt
- DomainEnums.kt
- Money.kt
- DomainEnums.kt
- DomainEnums.kt
- Money.kt
- app_database.dart
- AlphaTheme.kt
- IndianFinancialYear.kt
- IndianFinancialYear.kt
- CsvStatementParser.kt
- CsvStatementParser.kt
- theme.dart
- quick_add_sheet.dart
- AppModule.kt
- onboarding_screen.dart
- SmartFinancialAssistant.kt
- SmartFinancialAssistant.kt
- DomainEnums.kt
- DomainEnums.kt
- DomainEnums.kt
- DomainEnums.kt
- DomainEnums.kt
- DomainEnums.kt
- IndianCurrencyFormatter.kt
- file_security_validator.dart
- UpiReceiptOcrParser.kt
- UpiReceiptOcrParser.kt
- Alpha Finance
- DomainEnums.kt
- DomainEnums.kt
- ParserModels.kt
- MainActivity.kt
- ParserModels.kt
- PdfStatementParser.kt
- PdfStatementParser.kt
- background_service.dart
- main/com/alphafinance/core/parser/XlsxStatementParser.kt
- AlphaFinanceDao.kt
- SubScreen
- Charts.kt
- 005_production_db_hardening.sql
- ocr_service.dart
- ImportQueueState
- auth_screen.dart
- TransactionCategorizer.kt
- TransactionCategorizer.kt
- analysis_options.yaml
- AlphaRepository.kt
- DomainEnums.kt
- DomainEnums.kt
- SensitiveDataGuard.kt
- CommonCoreTest.kt
- DomainEnums.kt
- DomainEnums.kt
- SensitiveDataGuard.kt
- CommonCoreTest.kt
- supabase_config.dart
- SecurityBackupScreen.kt
- DomainEnums.kt
- DomainEnums.kt
- BackgroundWorkers.kt
- DomainEnums.kt
- DomainEnums.kt
- alpha_finance_reliability_test.dart
- ParserAndExportTest.kt
- ParserAndExportTest.kt
- AppDatabase
- main/com/alphafinance/core/parser/DuplicateDetector.kt
- index.ts
- HomeScreen.kt
- kotlin/com/alphafinance/core/parser/DuplicateDetector.kt
- alpha_finance_platform_test.dart
- export_service.dart
- MainTab
- IndianCurrencyFormatter
- IndianCurrencyFormatter

## God Nodes (most connected - your core abstractions)
1. `AlphaFinanceDao` - 94 edges
2. `AlphaRepository` - 70 edges
3. `AlphaViewModel` - 69 edges
4. `MainAppShell()` - 63 edges
5. `AlphaUiState` - 43 edges
6. `repositoryProvider` - 32 edges
7. `householdSnapshotProvider` - 30 edges
8. `WorkspaceEntity` - 26 edges
9. `AlphaFinanceDatabase` - 25 edges
10. `dependencies` - 25 edges

## Surprising Connections (you probably didn't know these)
- `TransactionDetailSheet()` --references--> `AuditLogEntity`  [EXTRACTED]
  app/src/main/kotlin/com/alphafinance/app/ui/screens/LedgerScreen.kt → core/database/src/main/kotlin/com/alphafinance/core/database/Entities.kt
- `AlphaRepository` --references--> `BillDebtEntity`  [EXTRACTED]
  app/src/main/kotlin/com/alphafinance/app/data/AlphaRepository.kt → core/database/src/main/kotlin/com/alphafinance/core/database/Entities.kt
- `AlphaRepository` --references--> `BudgetEntity`  [EXTRACTED]
  app/src/main/kotlin/com/alphafinance/app/data/AlphaRepository.kt → core/database/src/main/kotlin/com/alphafinance/core/database/Entities.kt
- `AlphaRepository` --references--> `FamilyMemberEntity`  [EXTRACTED]
  app/src/main/kotlin/com/alphafinance/app/data/AlphaRepository.kt → core/database/src/main/kotlin/com/alphafinance/core/database/Entities.kt
- `QuickAddTransactionSheet()` --references--> `FamilyMemberEntity`  [EXTRACTED]
  app/src/main/kotlin/com/alphafinance/app/ui/components/CommonComponents.kt → core/database/src/main/kotlin/com/alphafinance/core/database/Entities.kt

## Import Cycles
- None detected.

## Communities (161 total, 81 thin omitted)

### Community 0 - "Flutter Drift Generated Schema"
Cohesion: 0.01
Nodes (148): accountId, actorMemberId, amountPaise, authUserId, avgBuyPricePaise, category, colorHex, confidenceScore (+140 more)

### Community 1 - "Flutter AppDatabase & Indices"
Cohesion: 0.01
Nodes (124): _createPerformanceIndices, accountId, action, actorMemberId, amountPaise, authUserId, avgBuyPricePaise, category (+116 more)

### Community 2 - "AssistantScreen.kt"
Cohesion: 0.09
Nodes (4): MoreMenuRow(), MoreScreen(), OnboardingScreen(), SecurityLockScreen()

### Community 3 - "Flutter App Controller State"
Cohesion: 0.02
Nodes (77): accountMeta, accountPrivacyMeta, accounts, accountsProvider, activeId, activeMembers, activeWs, aggregateEntries (+69 more)

### Community 4 - "Flutter Double-Entry Ledger Engine"
Cohesion: 0.03
Nodes (69): accountId, action, actorMemberId, amount, AuditChainRecord, bankAndUpi, cashInHand, category (+61 more)

### Community 6 - "Flutter Home & Insights Screens"
Cohesion: 0.05
Nodes (28): _actionTile, _balanceCard, _heroStat, onOpenHub, onOpenImport, onOpenInsights, onOpenLedger, createState (+20 more)

### Community 7 - "Flutter Finance Repository"
Cohesion: 0.03
Nodes (58): addAccount, addBill, addBudget, addExpense, addGoal, addIncome, addInvestment, addMember (+50 more)

### Community 8 - "Flutter Statement Parser"
Cohesion: 0.03
Nodes (59): _aliases, amount, _buildRichDescription, category, _cleanMerchant, confidence, copyWith, dateMillis (+51 more)

### Community 10 - "Flutter AI Intelligence Service"
Cohesion: 0.03
Nodes (55): AiCategorizer, AiInsightItem, AiIntelligenceReport, AiIntelligenceService, analyze, anomalies, askAssistant, breakdown (+47 more)

### Community 11 - "Core Kotlin Exporters (CSV/Reports)"
Cohesion: 0.09
Nodes (8): CsvExporter, ExportReportData, PdfReportExporter, XlsxExporter, CsvExporter, ExportReportData, PdfReportExporter, XlsxExporter

### Community 12 - "Flutter App Entry & Lock Flow"
Cohesion: 0.06
Nodes (21): _autoLockTimeout, _bioEnabled, createState, dispose, _importKey, initialAuthChoiceDone, initialDarkMode, initialize (+13 more)

### Community 13 - "Core Kotlin Spending Intelligence"
Cohesion: 0.10
Nodes (22): CashFlowForecastPoint, DetectedRecurringExpense, FinancialInsight, InsightSeverity, CRITICAL, INFO, POSITIVE, WARNING (+14 more)

### Community 14 - "Core Kotlin Double-Entry (Compiled Copy)"
Cohesion: 0.11
Nodes (9): DoubleEntryEngine, SplitAllocation, AccountBalance, AuditRecord, JournalEntry, JournalLine, LedgerAccount, LedgerFinancialSummary (+1 more)

### Community 15 - "Core Kotlin Double-Entry Ledger"
Cohesion: 0.11
Nodes (9): DoubleEntryEngine, SplitAllocation, AccountBalance, AuditRecord, JournalEntry, JournalLine, LedgerAccount, LedgerFinancialSummary (+1 more)

### Community 17 - "Flutter Security & Biometrics Service"
Cohesion: 0.05
Nodes (40): authenticateBiometric, _bioEnabledKey, canUseBiometrics, clearAll, _cloudAiConsentKey, _constantTimeEquals, decryptJsonBackup, disablePin (+32 more)

### Community 18 - "privacyMaskedProvider"
Cohesion: 0.13
Nodes (38): _AlphaFinanceAppState, build, didChangeAppLifecycleState, _loadSecurityState, activeWorkspaceIdProvider, authChoiceDoneProvider, billsProvider, combinedViewProvider (+30 more)

### Community 19 - "Flutter pubspec Dependencies"
Cohesion: 0.05
Nodes (41): dependencies, crypto, csv, drift, encrypt, excel, file_picker, fl_chart (+33 more)

### Community 20 - "Flutter Unit & Audit Tests"
Cohesion: 0.14
Nodes (5): main, main, main, main, main

### Community 22 - "KeystoreCryptoManager.kt"
Cohesion: 0.09
Nodes (3): KeystoreCryptoManager, PinSecurityManager, PinRecord

### Community 24 - "Android ViewModel State Bundles"
Cohesion: 0.21
Nodes (21): AlphaUiState, CoreBundle, PlanningBundle, BudgetStatusItem, AlphaFinanceDatabase, AccountEntity, BillDebtEntity, BudgetEntity (+13 more)

### Community 25 - "nl_tx_parser.dart"
Cohesion: 0.11
Nodes (13): amount, category, confidence, date, _entryVerb, kind, merchant, NaturalLanguageTxDraft (+5 more)

### Community 26 - "import_screen.dart"
Cohesion: 0.06
Nodes (33): AlphaFinanceApp, importBatchesProvider, learnedMappingsProvider, AuthScreen, _AssistantPage, _AssistantPageState, busy, consumeSharedIntent (+25 more)

### Community 27 - "LedgerScreen.kt"
Cohesion: 0.10
Nodes (5): AccountsScreen(), FamilyScreen(), LedgerScreen(), SplitExpenseDialog(), TransactionDetailSheet()

### Community 28 - "domain.dart"
Cohesion: 0.06
Nodes (30): AccountGroup, AccountType, BillCategory, canEdit, canExport, canManageBudgets, canManageMembers, current (+22 more)

### Community 29 - "InsightsScreen.kt"
Cohesion: 0.10
Nodes (12): BadgeChip(), EmptyStateCard(), QuickAddTransactionSheet(), SectionHeader(), TransactionRow(), CashManagementScreen(), HomeScreen(), AiInsightsTab() (+4 more)

### Community 30 - "app_database.g.dart"
Cohesion: 0.12
Nodes (29): Account, AccountsCompanion, AuditLog, AuditLogsCompanion, BillsDebt, BillsDebtsCompanion, Budget, BudgetsCompanion (+21 more)

### Community 31 - "vault_service.dart"
Cohesion: 0.07
Nodes (23): _allowedExtensions, decryptBytes, deleteEncryptedFile, displayName, encryptAndStoreFile, encryptBytes, EncryptedVaultBlob, filePath (+15 more)

### Community 32 - "MainActivity.kt"
Cohesion: 0.12
Nodes (4): MainAppShell(), AlphaViewModel, ChatMessage, AssistantScreen()

### Community 33 - "alpha_finance_ci.yml"
Cohesion: 0.07
Nodes (27): run, jobs, verify, name, on, pull_request, push, branches (+19 more)

### Community 36 - "auth_screen.dart"
Cohesion: 0.06
Nodes (34): _SplashScreen, _FeedbackBanner, _ModeTab, _TrustPill, _KeypadIconBtn, actionLabel, AlphaEmptyState, AlphaGroupCard (+26 more)

### Community 38 - "money.dart"
Cohesion: 0.09
Nodes (19): abs, compareTo, formatCompact, formatIndian, fromRupees, _groupIndian, hashCode, isNegative (+11 more)

### Community 39 - "privacy_engine.dart"
Cohesion: 0.06
Nodes (30): aggregateEntries, canAccessAccount, canViewerAccess, code, description, displayName, fromCode, hiddenPrivateCount (+22 more)

### Community 40 - "supabase_service.dart"
Cohesion: 0.08
Nodes (20): acceptInvitation, client, conflictsResolved, currentUser, initialize, _initialized, isReady, message (+12 more)

### Community 47 - "ImportScreen.kt"
Cohesion: 0.13
Nodes (4): ImportScreen(), ImportTile(), ParsedTransactionCard(), queryFileName()

### Community 48 - "splitwise_engine.dart"
Cohesion: 0.12
Nodes (13): amount, compute, fromMemberId, isAllSettled, netBalanceByMember, SettlementTransfer, sharedEntryCount, simplifiedTransfers (+5 more)

### Community 50 - "DomainEnums.kt"
Cohesion: 0.12
Nodes (17): AccountType, BANK_CURRENT, BANK_SAVINGS, CASH_IN_HAND, CREDIT_CARD, EPF_PPF, EXPENSE_CATEGORY, FIXED_DEPOSIT (+9 more)

### Community 51 - "DomainEnums.kt"
Cohesion: 0.12
Nodes (17): AccountType, BANK_CURRENT, BANK_SAVINGS, CASH_IN_HAND, CREDIT_CARD, EPF_PPF, EXPENSE_CATEGORY, FIXED_DEPOSIT (+9 more)

### Community 52 - "DomainEnums.kt"
Cohesion: 0.15
Nodes (14): BudgetPeriod, ANNUAL, DAILY, MONTHLY, WEEKLY, StandardCategories, WorkspaceRole, ADMIN (+6 more)

### Community 53 - "DomainEnums.kt"
Cohesion: 0.12
Nodes (16): TransactionKind, BORROWED, CASH_DEPOSIT, CASH_WITHDRAWAL, CREDIT_CARD_PAYMENT, DEBT_REPAYMENT, EXPENSE, INCOME (+8 more)

### Community 55 - "DomainEnums.kt"
Cohesion: 0.15
Nodes (14): BudgetPeriod, ANNUAL, DAILY, MONTHLY, WEEKLY, StandardCategories, WorkspaceRole, ADMIN (+6 more)

### Community 56 - "DomainEnums.kt"
Cohesion: 0.12
Nodes (16): TransactionKind, BORROWED, CASH_DEPOSIT, CASH_WITHDRAWAL, CREDIT_CARD_PAYMENT, DEBT_REPAYMENT, EXPENSE, INCOME (+8 more)

### Community 58 - "app_database.dart"
Cohesion: 0.13
Nodes (14): Accounts, AuditLogs, BillsDebts, Budgets, FamilyMembers, ImportBatches, Investments, JournalEntries (+6 more)

### Community 59 - "AlphaTheme.kt"
Cohesion: 0.16
Nodes (5): AlphaFinanceTheme(), AppThemeMode, DARK, LIGHT, SYSTEM

### Community 64 - "theme.dart"
Cohesion: 0.06
Nodes (29): AlphaTheme, authGradient, _buildTextTheme, chartPalette, coral, dark, darkBg, darkBorder (+21 more)

### Community 65 - "quick_add_sheet.dart"
Cohesion: 0.10
Nodes (20): aiHint, amountCtrl, category, context, createState, dispose, fromAccId, initialKind (+12 more)

### Community 67 - "onboarding_screen.dart"
Cohesion: 0.12
Nodes (16): bankBalCtrl, bankNameCtrl, build, _buildStepOne, _buildStepTwo, cashCtrl, createFamily, createState (+8 more)

### Community 68 - "SmartFinancialAssistant.kt"
Cohesion: 0.24
Nodes (4): AssistantAnswer, AssistantContext, SmartFinancialAssistant, AiIntelligenceTest

### Community 69 - "SmartFinancialAssistant.kt"
Cohesion: 0.24
Nodes (4): AssistantAnswer, AssistantContext, SmartFinancialAssistant, AiIntelligenceTest

### Community 70 - "DomainEnums.kt"
Cohesion: 0.15
Nodes (13): BillCategory, CREDIT_CARD_DUE, ELECTRICITY, EMI, INSURANCE, INTERNET_MOBILE, LOAN, MONEY_BORROWED (+5 more)

### Community 71 - "DomainEnums.kt"
Cohesion: 0.15
Nodes (13): InvestmentType, BOND, EPF, ETF, FIXED_DEPOSIT, GOLD, MUTUAL_FUND, NPS (+5 more)

### Community 72 - "DomainEnums.kt"
Cohesion: 0.15
Nodes (13): PaymentMethod, AUTO_DEBIT, CARD_CREDIT, CARD_DEBIT, CASH, CHEQUE, IMPS, NEFT (+5 more)

### Community 73 - "DomainEnums.kt"
Cohesion: 0.15
Nodes (13): BillCategory, CREDIT_CARD_DUE, ELECTRICITY, EMI, INSURANCE, INTERNET_MOBILE, LOAN, MONEY_BORROWED (+5 more)

### Community 74 - "DomainEnums.kt"
Cohesion: 0.15
Nodes (13): InvestmentType, BOND, EPF, ETF, FIXED_DEPOSIT, GOLD, MUTUAL_FUND, NPS (+5 more)

### Community 75 - "DomainEnums.kt"
Cohesion: 0.15
Nodes (13): PaymentMethod, AUTO_DEBIT, CARD_CREDIT, CARD_DEBIT, CASH, CHEQUE, IMPS, NEFT (+5 more)

### Community 77 - "file_security_validator.dart"
Cohesion: 0.18
Nodes (9): FileSecurityValidator, maxCsvBytes, maxExcelBytes, maxImageBytes, maxPdfBytes, validateCsvLength, validateImage, validatePdf (+1 more)

### Community 80 - "Alpha Finance"
Cohesion: 0.11
Nodes (16): Live Supabase, Release blockers and remaining master requirements, Release verification, Alpha Finance, Configure Supabase, Data model, Local intelligence and recovery, Run and build (+8 more)

### Community 81 - "DomainEnums.kt"
Cohesion: 0.20
Nodes (10): ImportSource, BILL_PHOTO, CSV, EXCEL_XLSX, GPAY_SCREENSHOT, MANUAL, PAYTM_SCREENSHOT, PDF (+2 more)

### Community 82 - "DomainEnums.kt"
Cohesion: 0.20
Nodes (10): ImportSource, BILL_PHOTO, CSV, EXCEL_XLSX, GPAY_SCREENSHOT, MANUAL, PAYTM_SCREENSHOT, PDF (+2 more)

### Community 83 - "ParserModels.kt"
Cohesion: 0.30
Nodes (3): DocumentParseResult, IndianDateParser, ParsedTransaction

### Community 85 - "ParserModels.kt"
Cohesion: 0.27
Nodes (3): DocumentParseResult, IndianDateParser, ParsedTransaction

### Community 88 - "background_service.dart"
Cohesion: 0.25
Nodes (5): BackgroundService, callbackDispatcher, initialize, taskBillReminder, taskPeriodicSync

### Community 92 - "SubScreen"
Cohesion: 0.29
Nodes (7): SubScreen, ACCOUNTS, ASSISTANT, CASH, FAMILY, NONE, SECURITY

### Community 94 - "Charts.kt"
Cohesion: 0.19
Nodes (7): CategoryDonutChart(), IncomeExpenseBarChart(), LegendDot(), MonthlyBarPoint, SpendingHeatmap(), TrendLineChart(), AnalyticsTab()

### Community 95 - "005_production_db_hardening.sql"
Cohesion: 0.06
Nodes (50): idx_accounts_ws, idx_je_ref, idx_je_ws_ts, idx_jl_account, idx_jl_entry, idx_ws_members_user, idx_ws_members_ws, public.accounts (+42 more)

### Community 96 - "ocr_service.dart"
Cohesion: 0.29
Nodes (4): dispose, OcrService, recognizeImageFile, _recognizer

### Community 98 - "auth_screen.dart"
Cohesion: 0.05
Nodes (50): databaseProvider, securityProvider, supabaseProvider, _AuthScreenState, build, _busy, _confirmCtrl, _continueOffline (+42 more)

### Community 101 - "analysis_options.yaml"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 103 - "DomainEnums.kt"
Cohesion: 0.33
Nodes (6): AccountGroup, ASSET, EQUITY, EXPENSE, INCOME, LIABILITY

### Community 104 - "DomainEnums.kt"
Cohesion: 0.33
Nodes (6): RecurrenceFrequency, ANNUAL, DAILY, MONTHLY, QUARTERLY, WEEKLY

### Community 107 - "DomainEnums.kt"
Cohesion: 0.33
Nodes (6): AccountGroup, ASSET, EQUITY, EXPENSE, INCOME, LIABILITY

### Community 108 - "DomainEnums.kt"
Cohesion: 0.33
Nodes (6): RecurrenceFrequency, ANNUAL, DAILY, MONTHLY, QUARTERLY, WEEKLY

### Community 111 - "supabase_config.dart"
Cohesion: 0.40
Nodes (3): publishableKey, SupabaseConfig, url

### Community 113 - "DomainEnums.kt"
Cohesion: 0.40
Nodes (5): ReconciliationStatus, DUPLICATE_FLAGGED, PENDING, RECONCILED, UNCERTAIN

### Community 114 - "DomainEnums.kt"
Cohesion: 0.40
Nodes (5): SyncState, CONFLICT, LOCAL_ONLY, PENDING_UPLOAD, SYNCED

### Community 115 - "BackgroundWorkers.kt"
Cohesion: 0.17
Nodes (3): BillReminderWorker, OfflineSyncWorker, RecurringTransactionWorker

### Community 116 - "DomainEnums.kt"
Cohesion: 0.40
Nodes (5): ReconciliationStatus, DUPLICATE_FLAGGED, PENDING, RECONCILED, UNCERTAIN

### Community 117 - "DomainEnums.kt"
Cohesion: 0.40
Nodes (5): SyncState, CONFLICT, LOCAL_ONLY, PENDING_UPLOAD, SYNCED

### Community 152 - "HomeScreen.kt"
Cohesion: 0.20
Nodes (3): BalanceTile(), HeroMiniMetric(), QuickActionButton()

### Community 156 - "export_service.dart"
Cohesion: 0.05
Nodes (29): VisibilityLevel, _card, _otp, _passesLuhn, _pin, _pwd, redact, SensitiveDataGuard (+21 more)

### Community 157 - "MainTab"
Cohesion: 0.29
Nodes (6): MainTab, HOME, IMPORT, INSIGHTS, LEDGER, MORE

## Knowledge Gaps
- **1040 isolated node(s):** `id`, `name`, `type`, `currency`, `fyStartMonth` (+1035 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1449 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **81 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `JournalLinesCompanion` connect `app_database.g.dart` to `Flutter Drift Generated Schema`, `Flutter AppDatabase & Indices`, `Android AlphaRepository Data Layer`?**
  _High betweenness centrality (0.034) - this node is a cross-community bridge._
- **What connects `id`, `name`, `type` to the rest of the system?**
  _1040 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Flutter Drift Generated Schema` be split into smaller, more focused modules?**
  _Cohesion score 0.013422818791946308 - nodes in this community are weakly interconnected._
- **Why does `AlphaRepository` connect `Android AlphaRepository Data Layer` to `Android Room DAO & Backup`, `Android AlphaViewModel Planning`, `Android ViewModel State Bundles`, `MainActivity.kt`, `AlphaRepository.kt`, `SecurePrefsStore`, `AlphaRepository.kt`?**
  _High betweenness centrality (0.024) - this node is a cross-community bridge._
- **Should `Flutter AppDatabase & Indices` be split into smaller, more focused modules?**
  _Cohesion score 0.013986013986013986 - nodes in this community are weakly interconnected._
- **Why does `JournalEntriesCompanion` connect `app_database.g.dart` to `Flutter Drift Generated Schema`, `Flutter AppDatabase & Indices`, `app/MainActivity.kt`?**
  _High betweenness centrality (0.023) - this node is a cross-community bridge._
- **Should `AssistantScreen.kt` be split into smaller, more focused modules?**
  _Cohesion score 0.08787878787878788 - nodes in this community are weakly interconnected._