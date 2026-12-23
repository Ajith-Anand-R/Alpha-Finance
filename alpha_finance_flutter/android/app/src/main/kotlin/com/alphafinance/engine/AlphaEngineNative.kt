package com.alphafinance.engine

/**
 * Direct JNI binding to the unified pure-Rust `libalpha_engine.so` backend engine.
 * Every operation accepts a JSON payload and returns a `{"ok": ...}` or `{"error": ...}` envelope.
 */
object AlphaEngineNative {
    @Volatile
    private var loaded: Boolean = false

    val isAvailable: Boolean
        get() {
            if (!loaded) {
                synchronized(this) {
                    if (!loaded) {
                        loaded = try {
                            System.loadLibrary("alpha_engine")
                            true
                        } catch (_: UnsatisfiedLinkError) {
                            false
                        }
                    }
                }
            }
            return loaded
        }

    external fun callJson(op: String, payloadJson: String): String
}
