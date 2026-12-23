//! C-ABI (`extern "C"`) entry points for Flutter `dart:ffi`.
//! Zero MethodChannel serialization overhead; caller frees returned strings with
//! `alpha_engine_free_string`.

use std::ffi::{CStr, CString};
use std::os::raw::c_char;

fn to_c_string(s: String) -> *mut c_char {
    CString::new(s)
        .unwrap_or_else(|_| {
            CString::new(r#"{"error":"interior NUL byte"}"#).expect("static CString")
        })
        .into_raw()
}

/// Returns a static JSON string with engine version and capabilities.
/// Caller MUST free the returned pointer with `alpha_engine_free_string`.
#[unsafe(no_mangle)]
pub extern "C" fn alpha_engine_version() -> *mut c_char {
    to_c_string(crate::dispatch::call_json_envelope("version", "{}"))
}

/// Executes any engine operation encoded as UTF-8 strings.
/// Always returns a JSON envelope: `{"ok": ...}` or `{"error": ...}`.
/// Caller MUST free the returned pointer with `alpha_engine_free_string`.
///
/// # Safety
/// `op_ptr` and `payload_ptr` must be valid, NUL-terminated UTF-8 C strings
/// for the duration of the call.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn alpha_engine_call(
    op_ptr: *const c_char,
    payload_ptr: *const c_char,
) -> *mut c_char {
    if op_ptr.is_null() {
        return to_c_string(r#"{"error":"null op pointer"}"#.to_string());
    }
    // SAFETY: caller guarantees valid NUL-terminated C string.
    let op = match unsafe { CStr::from_ptr(op_ptr) }.to_str() {
        Ok(s) => s,
        Err(e) => return to_c_string(format!(r#"{{"error":"invalid UTF-8 op: {e}"}}"#)),
    };
    let payload = if payload_ptr.is_null() {
        "{}"
    } else {
        // SAFETY: caller guarantees valid NUL-terminated C string.
        match unsafe { CStr::from_ptr(payload_ptr) }.to_str() {
            Ok(s) => s,
            Err(e) => return to_c_string(format!(r#"{{"error":"invalid UTF-8 payload: {e}"}}"#)),
        }
    };
    to_c_string(crate::dispatch::call_json_envelope(op, payload))
}

/// Frees a string previously returned by `alpha_engine_call` or `alpha_engine_version`.
///
/// # Safety
/// `ptr` must be either null or a pointer returned by this library that has not been freed yet.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn alpha_engine_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        // SAFETY: pointer was produced by `CString::into_raw`.
        drop(unsafe { CString::from_raw(ptr) });
    }
}
