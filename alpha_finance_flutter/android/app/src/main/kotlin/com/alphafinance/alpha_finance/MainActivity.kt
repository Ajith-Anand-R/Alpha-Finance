package com.alphafinance.alpha_finance

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File
import java.io.FileOutputStream

/**
 * - Uses FlutterFragmentActivity (required by local_auth BiometricPrompt).
 * - Allows screenshots by default (user-toggleable FLAG_SECURE via SecurityService).
 * - Handles Android Share Sheet (ACTION_SEND / ACTION_SEND_MULTIPLE) for direct
 *   import of UPI screenshots, bills, PDF/CSV statements, and payment SMS text.
 */
class MainActivity : FlutterFragmentActivity() {

    private val securityChannel = "com.alphafinance/security"
    private val shareChannel = "com.alphafinance/share"
    private var pendingSharedPayload: Map<String, Any>? = null
    private var voiceRecognizer: SpeechRecognizer? = null
    private var voiceResult: MethodChannel.Result? = null
    private var voiceLanguage = "en-IN"
    private val voicePermission = 8102

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        captureShareIntent(intent)
    }

    private val maxSharedFileBytes = 15L * 1024L * 1024L
    private val maxShareItems = 8
    private var methodChannelShare: MethodChannel? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        captureShareIntent(intent)
        if (pendingSharedPayload != null) {
            methodChannelShare?.invokeMethod("onShareReceived", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, securityChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setFlagSecure" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        if (enabled) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(enabled)
                    }
                    else -> result.notImplemented()
                }
            }

        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "com.alphafinance/offline-voice").setMethodCallHandler { call, result ->
            when {
                call.method != "listen" -> result.notImplemented()
                Build.VERSION.SDK_INT < 31 ||
                    !SpeechRecognizer.isOnDeviceRecognitionAvailable(this) ->
                    result.error("unavailable", null, null)
                voiceResult != null -> result.error("busy", null, null)
                else -> {
                    voiceResult = result
                    voiceLanguage = if (call.argument<String>("language") == "ta") "ta-IN" else "en-IN"
                    if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                        listenOnDevice()
                    } else {
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), voicePermission)
                    }
                }
            }
        }

        MethodChannel(
            messenger, "com.alphafinance/receipt-image", StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()
        ).setMethodCallHandler { call, result ->
            if (call.method != "tiles") {
                result.notImplemented()
            } else {
                try {
                    result.success(ReceiptImage.tiles(cacheDir, call.argument<String>("path") ?: ""))
                } catch (_: Exception) {
                    result.success(emptyList<Map<String, Any>>())
                }
            }
        }

        MethodChannel(
            messenger, "com.alphafinance/local-tool-model", StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "status" -> result.success(LocalToolModelBridge.status())
                    "load" -> result.success(
                        LocalToolModelBridge.load(
                            context = applicationContext,
                            path = call.argument<String>("path") ?: "",
                            modelId = call.argument<String>("modelId") ?: "local.gguf",
                            contextTokens = call.argument<Int>("contextTokens") ?: 1024,
                            threadsOverride = call.argument<Int>("threads")
                        )
                    )
                    "unload" -> {
                        LocalToolModelBridge.unload()
                        result.success(LocalToolModelBridge.status())
                    }
                    "propose" -> result.success(
                        LocalToolModelBridge.propose(
                            prompt = call.argument<String>("prompt") ?: "",
                            toolSchemasJson = call.argument<String>("toolSchemasJson") ?: "{}",
                            maxTokens = call.argument<Int>("maxTokens") ?: 192
                        )
                    )
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("local_model_error", e.message ?: "Local model call failed", null)
            }
        }

        MethodChannel(
            messenger, "com.alphafinance/statement-pdf", StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "open" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        require(bytes != null)
                        result.success(StatementPdfText.open(applicationContext, bytes,
                            call.argument<String>("password") ?: ""))
                    }
                    "page" -> result.success(StatementPdfText.page(
                        call.argument<String>("id") ?: error("Missing PDF session"),
                        call.argument<Int>("index") ?: 0,
                        call.argument<Boolean>("render") ?: false))
                    "close" -> {
                        StatementPdfText.close(call.argument<String>("id") ?: "")
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (_: com.tom_roush.pdfbox.pdmodel.encryption.InvalidPasswordException) {
                result.error("password", "PDF password required or incorrect", null)
            } catch (error: Exception) {
                result.error("unreadable", error.message ?: "Could not read this PDF", null)
            }
        }

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shareChannel)
        methodChannelShare = channel
        channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "consumeSharedPayload" -> {
                        result.success(pendingSharedPayload)
                        pendingSharedPayload = null
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != voicePermission || voiceResult == null) return
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            listenOnDevice()
        } else {
            completeVoice(error = "permission")
        }
    }

    private fun listenOnDevice() {
        if (Build.VERSION.SDK_INT < 31) {
            completeVoice(error = "unavailable")
            return
        }
        try {
            val recognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(this)
            voiceRecognizer = recognizer
            recognizer.setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) {}
                override fun onBeginningOfSpeech() {}
                override fun onRmsChanged(rmsdB: Float) {}
                override fun onBufferReceived(buffer: ByteArray?) {}
                override fun onEndOfSpeech() {}
                override fun onPartialResults(partialResults: Bundle?) {}
                override fun onEvent(eventType: Int, params: Bundle?) {}
                override fun onError(error: Int) { completeVoice(error = "no_transcript") }
                override fun onResults(results: Bundle?) {
                    val text = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
                    completeVoice(text = text)
                }
            })
            recognizer.startListening(Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, voiceLanguage)
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            })
        } catch (_: Exception) {
            completeVoice(error = "unavailable")
        }
    }

    private fun completeVoice(text: String? = null, error: String? = null) {
        val result = voiceResult
        voiceResult = null
        voiceRecognizer?.destroy()
        voiceRecognizer = null
        if (error == null) result?.success(text) else result?.error(error, null, null)
    }

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        if (level >= TRIM_MEMORY_RUNNING_LOW) {
            Thread({ LocalToolModelBridge.unload() }, "alpha-llama-trim").apply {
                isDaemon = true
                start()
            }
        }
    }

    override fun onDestroy() {
        LocalToolModelBridge.unload()
        completeVoice(error = "cancelled")
        super.onDestroy()
    }

    @Suppress("DEPRECATION")
    private fun captureShareIntent(intent: Intent?) {
        if (intent == null) return
        val action = intent.action ?: return
        if (action == Intent.ACTION_SEND) {
            val mime = intent.type.orEmpty()
            val text = intent.getStringExtra(Intent.EXTRA_TEXT)
            val uri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            if (uri != null) {
                val cached = copyUriToCache(uri, mime)
                if (cached != null) {
                    pendingSharedPayload = mapOf("paths" to listOf(cached), "mime" to mime)
                }
            } else if (!text.isNullOrBlank()) {
                pendingSharedPayload = mapOf("text" to text.take(16000), "mime" to "text/plain")
            }
        } else if (action == Intent.ACTION_SEND_MULTIPLE) {
            val mime = intent.type.orEmpty()
            val uris = intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM) ?: return
            val paths = uris.take(maxShareItems).mapNotNull { copyUriToCache(it, mime) }
            if (paths.isNotEmpty()) {
                pendingSharedPayload = mapOf("paths" to paths, "mime" to mime)
            }
        }
    }

    private fun copyUriToCache(uri: Uri, mime: String): String? {
        if (uri.scheme != "content") return null
        var createdFile: File? = null
        return try {
            val contentType = contentResolver.getType(uri) ?: mime
            val ext = when {
                contentType.contains("pdf") -> ".pdf"
                contentType.contains("csv") -> ".csv"
                contentType.contains("spreadsheet") -> ".xlsx"
                contentType.contains("png") -> ".png"
                contentType.startsWith("image/") -> ".jpg"
                contentType == "text/plain" -> ".txt"
                else -> return null
            }
            val dir = File(cacheDir, "shared_imports").apply { mkdirs() }
            val outFile = File(dir, "share_${System.nanoTime()}$ext")
            createdFile = outFile
            var totalRead = 0L
            val copied = contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(outFile).use { output ->
                    val buffer = ByteArray(8192)
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        totalRead += read
                        if (totalRead > maxSharedFileBytes) {
                            throw SecurityException("Shared file exceeds the local import limit")
                        }
                        output.write(buffer, 0, read)
                    }
                }
                true
            } ?: false
            if (!copied || totalRead == 0L) {
                outFile.delete()
                null
            } else {
                outFile.absolutePath
            }
        } catch (_: Exception) {
            createdFile?.delete()
            null
        }
    }
}
