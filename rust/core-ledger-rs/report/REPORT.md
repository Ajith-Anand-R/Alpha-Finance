## `core-ledger-rs` in Rust

![core-ledger-rs report card](card.svg)

| | |
| --- | --- |
| Unit | `AlphaLedgerFacade.java` (Java) |
| Comparison | exact |
| Recorded cases matched | 458 / 458 |
| Speedup, call included | 21x (geometric mean) |
| Fallback to the original | 0.0% (0 of 458 recorded cases) |
| Switched on | not switched by `enable` |
| End state | not chosen |

Note: error messages not compared: 212 recorded errors checked by class only ('record --messages' compares the text too)

| Function | Cases | Original per call | Rust per call | Speedup |
| --- | ---: | ---: | ---: | ---: |
| `computeAuditHash` | 113 | 86.1 µs | 2.8 µs | 31x |
| `computeEntryFingerprint` | 72 | 128.7 µs | 2.1 µs | 62x |
| `verifyAuditChainJson` | 51 | 114.0 µs | 4.2 µs | 27x |
| `validateEntryJson` | 56 | 30.0 µs | 4.6 µs | 6.5x |
| `computeAccountBalancesJson` | 75 | 215.2 µs | 12.4 µs | 17x |
| `summarizeLedgerJson` | 91 | 137.6 µs | 10.5 µs | 13x |

Measured with `rust-anything report` on x86_64, 16 cores, Windows: `diff` replays every recorded case, `bench` times them on both sides as callers call them. Reproduce: `rust-anything diff` and `rust-anything bench` in the crate folder.
