## `core-ai-rs` in Rust

![core-ai-rs report card](card.svg)

| | |
| --- | --- |
| Unit | `AlphaAiFacade.java` (Java) |
| Comparison | exact |
| Recorded cases matched | 338 / 338 |
| Speedup, call included | 8.3x (geometric mean) |
| Fallback to the original | 0.0% (0 of 338 recorded cases) |
| Switched on | not switched by `enable` |
| End state | not chosen |

Note: error messages not compared: 179 recorded errors checked by class only ('record --messages' compares the text too)

| Function | Cases | Original per call | Rust per call | Speedup |
| --- | ---: | ---: | ---: | ---: |
| `normalizeMerchantKey` | 45 | 18.3 µs | 944 ns | 19x |
| `detectTransactionKind` | 52 | 6.2 µs | 851 ns | 7.3x |
| `categorizeJson` | 74 | 17.9 µs | 4.6 µs | 3.9x |
| `detectAnomaliesJson` | 72 | 121.5 µs | 9.9 µs | 12x |
| `detectRecurringJson` | 95 | 52.7 µs | 9.1 µs | 5.8x |

Measured with `rust-anything report` on x86_64, 16 cores, Windows: `diff` replays every recorded case, `bench` times them on both sides as callers call them. Reproduce: `rust-anything diff` and `rust-anything bench` in the crate folder.
