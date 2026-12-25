package com.alphafinance.alpha_finance

import android.app.ActivityManager
import android.content.Context
import java.io.File
import java.io.FileInputStream
import kotlin.math.max
import kotlin.math.min

/**
 * Android `llama.cpp` JNI bridge implementing the replaceable local tool-calling backend.
 * Keeps memory safe for low-RAM devices (e.g. Redmi A3x) with mmap loading, free-RAM guards,
 * bounded context windows, and automatic unload on low-memory signals.
 */
object LocalToolModelBridge {
    private const val MIN_HEADROOM_BYTES = 250L * 1024L * 1024L // 250 MB safety cushion
    private const val MAX_MODEL_BYTES = 2500L * 1024L * 1024L

    val nativeAvailable: Boolean by lazy {
        try {
            System.loadLibrary("alpha_llama")
            true
        } catch (_: UnsatisfiedLinkError) {
            false
        }
    }

    @Volatile
    private var currentModelId: String? = null

    @Volatile
    private var currentContextTokens: Int = 0

    private external fun nativeLoad(
        path: String,
        modelId: String,
        contextTokens: Int,
        threads: Int
    ): Boolean

    private external fun nativeUnload()
    private external fun nativeIsLoaded(): Boolean
    private external fun nativePropose(prompt: String, maxTokens: Int): String?

    fun status(): Map<String, Any?> {
        val loaded = nativeAvailable && nativeIsLoaded()
        val note = when {
            !nativeAvailable -> "llama.cpp native library not bundled for this ABI."
            loaded -> "Running ${currentModelId ?: "GGUF model"} locally via llama.cpp (mmap, n_ctx=$currentContextTokens)."
            else -> "llama.cpp ready. Import a quantized GGUF model (e.g. FunctionGemma 270M Q4)."
        }
        return mapOf(
            "nativeAvailable" to nativeAvailable,
            "loaded" to loaded,
            "runtime" to if (nativeAvailable) "llama.cpp" else "none",
            "modelId" to if (loaded) currentModelId else null,
            "contextTokens" to if (loaded) currentContextTokens else 0,
            "note" to note,
        )
    }

    fun load(
        context: Context,
        path: String,
        modelId: String,
        contextTokens: Int,
        threadsOverride: Int?
    ): Map<String, Any?> {
        check(nativeAvailable) { "llama.cpp native library is unavailable on this device." }
        val file = File(path)
        require(file.exists() && file.isFile) { "Model file not found." }
        val size = file.length()
        require(size in 32..MAX_MODEL_BYTES) { "Model file size is outside safe mobile bounds." }

        // Verify GGUF magic bytes before touching native code.
        val header = ByteArray(4)
        FileInputStream(file).use { input ->
            require(input.read(header) == 4 && header.decodeToString() == "GGUF") {
                "Invalid GGUF model header."
            }
        }

        // Low-RAM safety guard (crucial for Redmi A3x and background apps).
        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
        if (am != null) {
            val info = ActivityManager.MemoryInfo()
            am.getMemoryInfo(info)
            if (info.availMem < size + MIN_HEADROOM_BYTES) {
                error("Not enough free RAM to safely load this model. Using fast deterministic parser instead.")
            }
        }

        val cores = Runtime.getRuntime().availableProcessors()
        val threads = (threadsOverride ?: max(1, min(4, cores - 2))).coerceIn(1, 6)
        val nCtx = contextTokens.coerceIn(256, 2048)

        check(nativeLoad(file.absolutePath, modelId, nCtx, threads)) {
            "llama.cpp failed to load this GGUF file."
        }
        currentModelId = modelId
        currentContextTokens = nCtx
        return status()
    }

    fun unload() {
        if (nativeAvailable) {
            nativeUnload()
        }
        currentModelId = null
        currentContextTokens = 0
    }

    fun propose(prompt: String, toolSchemasJson: String, maxTokens: Int): String? {
        if (!nativeAvailable || !nativeIsLoaded()) return null
        val fullPrompt = buildString {
            append("You are a strict finance command router. ")
            append("Output ONLY one valid JSON object matching one of these tool schemas. ")
            append("Never calculate totals or add commentary.\n")
            append("Schemas: ").append(toolSchemasJson.take(3200)).append("\n")
            append("User: ").append(prompt.take(500)).append("\n")
            append("JSON: ")
        }
        return nativePropose(fullPrompt, maxTokens.coerceIn(16, 256))
    }
}
