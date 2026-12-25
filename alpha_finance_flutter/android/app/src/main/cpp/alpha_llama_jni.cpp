#include <jni.h>
#include <android/log.h>
#include <algorithm>
#include <mutex>
#include <string>
#include <vector>

#include "llama.h"

#define LOG_TAG "AlphaLlama"
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)

namespace {

std::mutex g_mutex;
llama_model* g_model = nullptr;
llama_context* g_ctx = nullptr;
std::string g_model_id;
int g_n_ctx = 0;
bool g_backend_ready = false;

void free_locked() {
    if (g_ctx != nullptr) {
        llama_free(g_ctx);
        g_ctx = nullptr;
    }
    if (g_model != nullptr) {
        llama_model_free(g_model);
        g_model = nullptr;
    }
    g_model_id.clear();
    g_n_ctx = 0;
}

bool has_complete_json_object(const std::string& text) {
    size_t start = text.find('{');
    if (start == std::string::npos) return false;
    int depth = 0;
    bool in_str = false;
    bool esc = false;
    for (size_t i = start; i < text.size(); ++i) {
        char c = text[i];
        if (esc) {
            esc = false;
            continue;
        }
        if (c == '\\' && in_str) {
            esc = true;
            continue;
        }
        if (c == '"') {
            in_str = !in_str;
            continue;
        }
        if (in_str) continue;
        if (c == '{') {
            depth++;
        } else if (c == '}') {
            depth--;
            if (depth == 0) return true;
        }
    }
    return false;
}

void fill_batch_tokens(
    llama_batch_ext* batch,
    const llama_token* tokens,
    int32_t n_tokens,
    llama_pos pos_0,
    bool output_last_logits
) {
    llama_batch_ext_clear(batch);
    for (int32_t i = 0; i < n_tokens; ++i) {
        const int32_t idx = llama_batch_ext_add_token(batch, 0, tokens[i]);
        const llama_pos pos = pos_0 + i;
        llama_batch_ext_set_pos(batch, idx, &pos);
    }
    if (output_last_logits && n_tokens > 0) {
        llama_batch_ext_set_output_logits(batch, n_tokens - 1, true);
    }
}

std::string sanitize_utf8(const std::string& input) {
    std::string out;
    out.reserve(input.size());
    const size_t n = input.size();
    size_t i = 0;
    while (i < n) {
        const unsigned char c = static_cast<unsigned char>(input[i]);
        if (c == 0) {
            ++i;
            continue;
        }
        if (c < 0x80) {
            out.push_back(static_cast<char>(c));
            ++i;
        } else if ((c & 0xE0) == 0xC0 && i + 1 < n &&
                   (static_cast<unsigned char>(input[i + 1]) & 0xC0) == 0x80) {
            out.append(input, i, 2);
            i += 2;
        } else if ((c & 0xF0) == 0xE0 && i + 2 < n &&
                   (static_cast<unsigned char>(input[i + 1]) & 0xC0) == 0x80 &&
                   (static_cast<unsigned char>(input[i + 2]) & 0xC0) == 0x80) {
            out.append(input, i, 3);
            i += 3;
        } else if ((c & 0xF8) == 0xF0 && i + 3 < n &&
                   (static_cast<unsigned char>(input[i + 1]) & 0xC0) == 0x80 &&
                   (static_cast<unsigned char>(input[i + 2]) & 0xC0) == 0x80 &&
                   (static_cast<unsigned char>(input[i + 3]) & 0xC0) == 0x80) {
            // Skip 4-byte UTF-8 sequences only if needed? Keep valid UTF-8; ART handles standard UTF-8 via NewStringUTF except NUL and CESU-8 surrogates.
            out.push_back(' ');
            i += 4;
        } else {
            ++i;
        }
    }
    return out;
}

std::string jstring_to_std(JNIEnv* env, jstring s) {
    if (s == nullptr) return {};
    const char* chars = env->GetStringUTFChars(s, nullptr);
    if (chars == nullptr) return {};
    std::string out(chars);
    env->ReleaseStringUTFChars(s, chars);
    return out;
}

} // namespace

extern "C" {

JNIEXPORT jboolean JNICALL
Java_com_alphafinance_alpha_1finance_LocalToolModelBridge_nativeLoad(
    JNIEnv* env,
    jobject /* this */,
    jstring jpath,
    jstring jmodelId,
    jint contextTokens,
    jint threads
) {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (!g_backend_ready) {
        llama_backend_init();
        g_backend_ready = true;
    }
    free_locked();

    const std::string path = jstring_to_std(env, jpath);
    const std::string model_id = jstring_to_std(env, jmodelId);
    if (path.empty()) return JNI_FALSE;

    const int n_ctx = std::clamp(static_cast<int>(contextTokens), 256, 2048);
    const int n_threads = std::clamp(static_cast<int>(threads), 1, 6);

    llama_model_params mparams = llama_model_default_params();
    mparams.load_mode = LLAMA_LOAD_MODE_MMAP;

    llama_model* model = llama_model_load_from_file(path.c_str(), mparams);
    if (model == nullptr) {
        LOGE("Failed to load GGUF model from %s", path.c_str());
        return JNI_FALSE;
    }

    llama_context_params cparams = llama_context_default_params();
    cparams.n_ctx = static_cast<uint32_t>(n_ctx);
    cparams.n_batch = 128;
    cparams.n_threads = n_threads;
    cparams.n_threads_batch = n_threads;

    llama_context* ctx = llama_init_from_model(model, cparams);
    if (ctx == nullptr) {
        LOGE("Failed to allocate llama context (n_ctx=%d)", n_ctx);
        llama_model_free(model);
        return JNI_FALSE;
    }

    g_model = model;
    g_ctx = ctx;
    g_model_id = model_id;
    g_n_ctx = n_ctx;
    LOGI("Loaded local GGUF model '%s' (n_ctx=%d, threads=%d, mmap=true)",
         g_model_id.c_str(), g_n_ctx, n_threads);
    return JNI_TRUE;
}

JNIEXPORT void JNICALL
Java_com_alphafinance_alpha_1finance_LocalToolModelBridge_nativeUnload(
    JNIEnv* /* env */,
    jobject /* this */
) {
    std::lock_guard<std::mutex> lock(g_mutex);
    free_locked();
    LOGI("Unloaded local GGUF model");
}

JNIEXPORT jboolean JNICALL
Java_com_alphafinance_alpha_1finance_LocalToolModelBridge_nativeIsLoaded(
    JNIEnv* /* env */,
    jobject /* this */
) {
    std::lock_guard<std::mutex> lock(g_mutex);
    return (g_model != nullptr && g_ctx != nullptr) ? JNI_TRUE : JNI_FALSE;
}

JNIEXPORT jstring JNICALL
Java_com_alphafinance_alpha_1finance_LocalToolModelBridge_nativePropose(
    JNIEnv* env,
    jobject /* this */,
    jstring jprompt,
    jint maxTokens
) {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_model == nullptr || g_ctx == nullptr) {
        return nullptr;
    }

    const std::string prompt = jstring_to_std(env, jprompt);
    if (prompt.empty()) return nullptr;

    const llama_vocab* vocab = llama_model_get_vocab(g_model);
    if (vocab == nullptr) return nullptr;

    const int n_gen = std::clamp(static_cast<int>(maxTokens), 16, 256);
    int32_t max_prompt = std::max(64, g_n_ctx - n_gen - 8);
    std::vector<llama_token> tokens(max_prompt);
    int32_t n_prompt = llama_tokenize(
        vocab,
        prompt.c_str(),
        static_cast<int32_t>(prompt.size()),
        tokens.data(),
        max_prompt,
        true,
        true
    );
    if (n_prompt <= 0) {
        LOGE("Prompt tokenization failed or exceeded context window (n_ctx=%d)", g_n_ctx);
        return nullptr;
    }
    tokens.resize(n_prompt);

    llama_memory_clear(llama_get_memory(g_ctx), true);

    llama_batch_ext* batch = llama_batch_ext_init(g_ctx);
    if (batch == nullptr) {
        LOGE("Failed to allocate llama_batch_ext");
        return nullptr;
    }

    // Prefill prompt in chunks <= n_batch (128) so long prompts never overflow the batch buffer.
    constexpr int32_t kBatchSize = 128;
    for (int32_t offset = 0; offset < n_prompt; offset += kBatchSize) {
        const int32_t chunk = std::min(kBatchSize, n_prompt - offset);
        const bool is_last = (offset + chunk == n_prompt);
        fill_batch_tokens(batch, tokens.data() + offset, chunk, offset, is_last);
        if (llama_process(g_ctx, LLAMA_PROCESS_TYPE_DECODE, batch) != 0) {
            LOGE("llama_process failed on prompt chunk (%d..%d / %d)", offset, offset + chunk, n_prompt);
            llama_batch_ext_free(batch);
            return nullptr;
        }
    }

    llama_sampler* sampler = llama_sampler_chain_init(llama_sampler_chain_default_params());
    llama_sampler_chain_add(sampler, llama_sampler_init_greedy());

    std::string output;
    output.reserve(512);
    char piece[128];
    llama_pos cur_pos = n_prompt;

    for (int i = 0; i < n_gen; ++i) {
        llama_token tok = llama_sampler_sample(sampler, g_ctx, -1);
        if (llama_vocab_is_eog(vocab, tok)) break;

        int32_t len = llama_token_to_piece(vocab, tok, piece, sizeof(piece), 0, true);
        if (len > 0) {
            output.append(piece, static_cast<size_t>(len));
            if (output.size() > 8192 || has_complete_json_object(output)) {
                break;
            }
        }

        if (cur_pos + 1 >= g_n_ctx) break;
        fill_batch_tokens(batch, &tok, 1, cur_pos, true);
        if (llama_process(g_ctx, LLAMA_PROCESS_TYPE_DECODE, batch) != 0) break;
        ++cur_pos;
    }

    llama_sampler_free(sampler);
    llama_batch_ext_free(batch);
    const std::string safe_out = sanitize_utf8(output);
    return env->NewStringUTF(safe_out.c_str());
}

} // extern "C"
