package com.alphafinance.engine

/**
 * Direct JNI binding to the unified pure-Rust `libalpha_engine.so` backend engine.
 * Also supports loading the individual `rust-anything`-verified core crates if present.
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
