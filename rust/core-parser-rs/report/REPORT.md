## `core-parser-rs` in Rust

![core-parser-rs report card](card.svg)

| | |
| --- | --- |
| Unit | `AlphaParserFacade.java` (Java) |
| Comparison | exact |
| Recorded cases matched | 502 / 502 |
| Speedup, call included | 11x (geometric mean) |
| Fallback to the original | 0.0% (0 of 502 recorded cases) |
| Switched on | not switched by `enable` |
| End state | not chosen |

Note: error messages not compared: 234 recorded errors checked by class only ('record --messages' compares the text too)

| Function | Cases | Original per call | Rust per call | Speedup |
| --- | ---: | ---: | ---: | ---: |
| `merchantSimilarity` | 62 | 25.3 µs | 1.3 µs | 20x |
| `detectOcrSource` | 44 | 1.5 µs | 680 ns | 2.1x |
| `parseIndianDate` | 41 | 197.4 µs | 776 ns | 254x |
| `extractFirstIndianDate` | 40 | 3.8 µs | 604 ns | 6.2x |
| `parseCsvRowsJson` | 39 | 4.5 µs | 503 ns | 9.0x |
| `parseCsvStatementJson` | 96 | 207.3 µs | 12.4 µs | 17x |
| `parseUpiReceiptOcrJson` | 96 | 19.2 µs | 4.5 µs | 4.3x |
| `reconcileAgainstLedgerJson` | 84 | 85.1 µs | 14.3 µs | 5.9x |

Measured with `rust-anything report` on x86_64, 16 cores, Windows: `diff` replays every recorded case, `bench` times them on both sides as callers call them. Reproduce: `rust-anything diff` and `rust-anything bench` in the crate folder.
