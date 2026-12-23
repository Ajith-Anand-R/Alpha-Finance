//! Android/JVM JNI bridge for Kotlin callers in `app/` and `alpha_finance_flutter/android/`.
//!
//! Kotlin signature:
//! ```kotlin
//! package com.alphafinance.engine
//! object AlphaEngineNative {
//!     init { System.loadLibrary("alpha_engine") }
//!     external fun callJson(op: String, payloadJson: String): String
//! }
//! ```

use jni::JNIEnv;
use jni::objects::{JClass, JString};
use jni::sys::jstring;

#[unsafe(no_mangle)]
pub extern "system" fn Java_com_alphafinance_engine_AlphaEngineNative_callJson<'local>(
    mut env: JNIEnv<'local>,
    _class: JClass<'local>,
    op: JString<'local>,
    payload: JString<'local>,
) -> jstring {
    let op_str: String = match env.get_string(&op) {
        Ok(s) => s.into(),
        Err(e) => {
            let msg = format!(r#"{{"error":"invalid op jstring: {e}"}}"#);
            return env
                .new_string(msg)
                .map(|s| s.into_raw())
                .unwrap_or(std::ptr::null_mut());
        }
    };
    let payload_str: String = match env.get_string(&payload) {
        Ok(s) => s.into(),
        Err(e) => {
            let msg = format!(r#"{{"error":"invalid payload jstring: {e}"}}"#);
            return env
                .new_string(msg)
                .map(|s| s.into_raw())
                .unwrap_or(std::ptr::null_mut());
        }
    };
    let out = crate::dispatch::call_json_envelope(&op_str, &payload_str);
    env.new_string(out)
        .map(|s| s.into_raw())
        .unwrap_or(std::ptr::null_mut())
}
