package com.alphafinance.core.ai

import com.alphafinance.core.common.TransactionKind

data class CategoryPrediction(
    val category: String,
    val confidence: Float,
    val matchedRule: String,
    val isIncome: Boolean = false
)

/**
 * On-device Indian-context transaction categorizer combining merchant dictionary rules,
 * token keyword scoring, and user-correction learning weights stored locally in Room.
 * Runs 100% offline with zero network calls or data leakage.
 */
object TransactionCategorizer {

    private val EXPENSE_RULES: List<Pair<String, List<String>>> = listOf(
        "Groceries" to listOf(
            "blinkit", "zepto", "instamart", "bigbasket", "bbdaily", "dmart", "d-mart",
            "reliance smart", "reliance fresh", "more supermarket", "spencer", "jiomart",
            "nature's basket", "star bazaar", "grocery", "groceries", "supermarket", "kirana",
            "vegetable", "vegetables", "fruits", "milk", "dairy", "mother dairy", "amul", "country delight"
        ),
        "Food & Dining" to listOf(
            "swiggy", "zomato", "dominos", "domino's", "pizza hut", "mcdonalds", "mcdonald",
            "kfc", "burger king", "subway", "starbucks", "cafe coffee day", "ccd", "barista",
            "chai point", "haldiram", "bikanervala", "saravana bhavan", "barbeque nation",
            "restaurant", "cafe", "bakery", "biryani", "dining", "food", "eatclub", "box8", "faasos"
        ),
        "Fuel & Transport" to listOf(
            "uber", "ola", "rapido", "namma yatri", "blusmart", "indianoil", "indian oil",
            "iocl", "bharat petroleum", "bpcl", "hpcl", "hindustan petroleum", "shell", "petrol",
            "diesel", "fuel", "fastag", "metro", "dmrc", "bmrc", "auto", "cab", "toll", "parking",
            "redbus", "abhibus"
        ),
        "Rent & Housing" to listOf(
            "rent", "nobroker", "magicbricks", "housing.com", "nestaway", "mygate", "society",
            "maintenance", "landlord", "pg rent", "hostel", "deposit", "brokerage", "urban company",
            "urbanclap", "plumber", "electrician", "carpenter", "furniture", "ikea", "pepperfry"
        ),
        "Utilities & Bills" to listOf(
            "bescom", "msedcl", "tata power", "adani electricity", "bses", "tneb", "cesc",
            "electricity", "power bill", "water bill", "bwssb", "indane", "hp gas", "bharat gas",
            "mahanagar gas", "igl", "gas cylinder", "jio", "airtel", "vodafone", "vi ", "bsnl",
            "act fibernet", "hathway", "broadband", "wifi", "recharge", "postpaid", "prepaid", "dth",
            "tata play", "dish tv", "cred bill", "bharat billpay", "bbps"
        ),
        "Healthcare" to listOf(
            "apollo", "1mg", "tata 1mg", "pharmeasy", "netmeds", "medplus", "practo", "max hospital",
            "fortis", "manipal", "aiims", "narayana", "clinic", "hospital", "doctor", "pharmacy",
            "chemist", "medical", "medicine", "diagnostics", "lal path", "thyrocare", "dental",
            "opticals", "lenskart", "lab test", "health check"
        ),
        "Shopping" to listOf(
            "amazon", "flipkart", "myntra", "ajio", "nykaa", "meesho", "tatacliq", "croma",
            "reliance digital", "vijay sales", "decathlon", "zara", "h&m", "westside", "pantaloons",
            "shoppers stop", "lifestyle", "max fashion", "zudio", "firstcry", "mall", "apparel",
            "electronics", "clothing", "shopping"
        ),
        "Entertainment" to listOf(
            "bookmyshow", "pvr", "inox", "cinepolis", "movie", "cinema", "concert", "event",
            "gaming", "steam", "playstation", "xbox", "bowling", "amusement", "wonderla"
        ),
        "Subscriptions" to listOf(
            "netflix", "prime video", "amazon prime", "hotstar", "disney+", "jiocinema", "sonyliv",
            "zee5", "spotify", "youtube premium", "apple music", "icloud", "google one", "chatgpt",
            "openai", "microsoft 365", "adobe", "notion", "linkedin premium", "subscription", "membership"
        ),
        "Travel" to listOf(
            "irctc", "makemytrip", "mmt", "goibibo", "cleartrip", "yatra", "easemytrip", "ixigo",
            "indigo", "air india", "vistara", "akasa", "spicejet", "flight", "hotel", "oyo",
            "airbnb", "treebo", "fabhotel", "railway", "train ticket", "visa", "forex"
        ),
        "Education" to listOf(
            "school", "college", "university", "tuition", "coaching", "fees", "byju", "unacademy",
            "coursera", "udemy", "upgrad", "books", "stationery", "exam fee", "kindergarten"
        ),
        "Insurance" to listOf(
            "lic", "hdfc life", "icici prudential", "sbi life", "max life", "bajaj allianz",
            "hdfc ergo", "icici lombard", "star health", "care health", "acko", "digit",
            "policybazaar", "insurance", "premium", "term plan", "mediclaim"
        ),
        "Personal Care" to listOf(
            "salon", "barber", "haircut", "spa", "looks", "naturals", "lakme", "cult.fit", "cultfit",
            "gym", "fitness", "yoga", "cosmetics", "skincare", "grooming", "laundry", "dry clean"
        ),
        "Family & Kids" to listOf(
            "baby", "diaper", "pampers", "toys", "hamleys", "school bus", "daycare", "allowance",
            "parents", "family support", "home transfer"
        ),
        "EMI & Interest" to listOf(
            "emi", "loan repayment", "home loan", "car loan", "personal loan", "bajaj finserv",
            "interest charge", "finance charge", "late fee", "nach", "ecs"
        ),
        "Taxes & Fees" to listOf(
            "income tax", "gst", "advance tax", "tds", "challan", "nsdl", "municipal tax",
            "property tax", "bank charges", "sms charge", "annual fee", "processing fee",
            "stamp duty", "penalty", "convenience fee"
        ),
        "Gifts & Charity" to listOf(
            "gift", "donation", "charity", "temple", "mandir", "church", "mosque", "ngo",
            "giveindia", "ketto", "milaap", "wedding", "festival", "diwali", "birthday"
        )
    )

    private val INCOME_RULES: List<Pair<String, List<String>>> = listOf(
        "Salary" to listOf("salary", "payroll", "stipend", "sal cr", "wages", "monthly pay", "bonus"),
        "Business Income" to listOf("invoice", "client payment", "settlement", "razorpay", "stripe", "payout", "business"),
        "Freelance" to listOf("freelance", "consulting", "retainer", "project fee", "honorarium"),
        "Interest" to listOf("interest", "int.pd", "int pd", "sbint", "fd int", "savings interest", "rd interest"),
        "Dividends" to listOf("dividend", "div cr", "ach div"),
        "Rental Income" to listOf("rent received", "tenant", "lease credit"),
        "Cashback & Rewards" to listOf("cashback", "reward", "scratch card", "points redeemed", "supercoin"),
        "Refund" to listOf("refund", "reversal", "rev-", "return credit", "chargeback"),
        "Gift Received" to listOf("gift received", "shagun", "birthday gift")
    )

    private val TRANSFER_KEYWORDS = listOf(
        "self transfer", "own account", "internal transfer", "sweep", "neft own", "imps self",
        "fund transfer to self", "to self", "wallet topup", "add money"
    )

    private val ATM_KEYWORDS = listOf(
        "atm", "cwdr", "cash wdl", "cash withdrawal", "nfs/", "atm wdl", "atm cash", "cardless cash"
    )

    private val CREDIT_CARD_BILL_KEYWORDS = listOf(
        "credit card bill", "cc bill", "cred club", "billpay cc", "card payment", "autopay cc",
        "hdfc credit card", "icici credit card", "sbi card", "axis credit card", "amex payment"
    )

    private val INVESTMENT_KEYWORDS = listOf(
        "zerodha", "groww", "upstox", "angel one", "kuvera", "coin by zerodha", "iccl", "bse star",
        "sip", "mutual fund", "ppf", "epf", "nps", "sovereign gold", "sgb", "fixed deposit", "fd create"
    )

    fun detectTransactionKind(text: String, isCredit: Boolean): TransactionKind {
        val lower = text.lowercase()
        if (ATM_KEYWORDS.any { lower.contains(it) }) return TransactionKind.CASH_WITHDRAWAL
        if (CREDIT_CARD_BILL_KEYWORDS.any { lower.contains(it) }) return TransactionKind.CREDIT_CARD_PAYMENT
        if (INVESTMENT_KEYWORDS.any { lower.contains(it) } && !isCredit) return TransactionKind.INVESTMENT_BUY
        if (TRANSFER_KEYWORDS.any { lower.contains(it) }) return TransactionKind.TRANSFER
        if (isCredit && (lower.contains("refund") || lower.contains("reversal"))) return TransactionKind.REFUND
        if (lower.contains("cash deposit") || lower.contains("cdm") || lower.contains("cdep")) return TransactionKind.CASH_DEPOSIT
        return if (isCredit) TransactionKind.INCOME else TransactionKind.EXPENSE
    }

    /**
     * Categorizes a transaction description/merchant using local user-learned overrides first,
     * followed by Indian merchant/keyword rules.
     */
    fun categorize(
        merchantOrDescription: String,
        isIncome: Boolean = false,
        learnedMappings: Map<String, String> = emptyMap()
    ): CategoryPrediction {
        val lower = merchantOrDescription.lowercase().trim()
        if (lower.isEmpty()) {
            return CategoryPrediction(
                category = if (isIncome) "Other Income" else "Miscellaneous",
                confidence = 0.2f,
                matchedRule = "default",
                isIncome = isIncome
            )
        }

        // 1. Check user-corrected learned mappings (highest priority)
        val normalizedKey = normalizeMerchantKey(lower)
        learnedMappings[normalizedKey]?.let { learned ->
            return CategoryPrediction(
                category = learned,
                confidence = 0.98f,
                matchedRule = "learned:$normalizedKey",
                isIncome = isIncome
            )
        }
        learnedMappings.entries.firstOrNull { (k, _) ->
            k.length >= 3 && (normalizedKey.contains(k) || lower.contains(k))
        }?.let { (k, v) ->
            return CategoryPrediction(
                category = v,
                confidence = 0.92f,
                matchedRule = "learned_partial:$k",
                isIncome = isIncome
            )
        }

        // 2. Dictionary & keyword scoring
        val rules = if (isIncome) INCOME_RULES else EXPENSE_RULES
        var bestCategory: String? = null
        var bestScore = 0
        var bestKeyword = ""

        for ((category, keywords) in rules) {
            var score = 0
            var matchedKw = ""
            for (kw in keywords) {
                if (lower.contains(kw)) {
                    val weight = if (kw.length >= 6) 3 else 2
                    if (weight > score) {
                        score = weight
                        matchedKw = kw
                    } else {
                        score += 1
                    }
                }
            }
            if (score > bestScore) {
                bestScore = score
                bestCategory = category
                bestKeyword = matchedKw
            }
        }

        if (bestCategory != null) {
            val confidence = (0.72f + (bestScore.coerceAtMost(5) * 0.05f)).coerceAtMost(0.96f)
            return CategoryPrediction(
                category = bestCategory,
                confidence = confidence,
                matchedRule = "keyword:$bestKeyword",
                isIncome = isIncome
            )
        }

        return CategoryPrediction(
            category = if (isIncome) "Other Income" else "Miscellaneous",
            confidence = 0.35f,
            matchedRule = "fallback",
            isIncome = isIncome
        )
    }

    fun normalizeMerchantKey(raw: String): String =
        raw.lowercase()
            .replace(Regex("(?i)(upi|paytm|gpay|phonepe|okaxis|okicici|okhdfcbank|oksbi|ybl|ibl|axl|pvt|ltd|private|limited|india)"), " ")
            .replace(Regex("[^a-z0-9 ]"), " ")
            .replace(Regex("\\s+"), " ")
            .trim()
}
