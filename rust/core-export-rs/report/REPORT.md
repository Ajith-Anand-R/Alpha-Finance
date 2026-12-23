## `core-export-rs` in Rust

![core-export-rs report card](card.svg)

| | |
| --- | --- |
| Unit | `AlphaExportFacade.java` (Java) |
| Comparison | exact |
| Recorded cases matched | 328 / 328 |
| Speedup, call included | 6.2x (geometric mean) |
| Fallback to the original | 0.0% (0 of 328 recorded cases) |
| Switched on | not switched by `enable` |
| End state | not chosen |

Note: error messages not compared: 286 recorded errors checked by class only ('record --messages' compares the text too)

| Function | Cases | Original per call | Rust per call | Speedup |
| --- | ---: | ---: | ---: | ---: |
| `exportTransactionsCsv` | 65 | 119.8 µs | 23.3 µs | 5.2x |
| `exportReportPdf` | 131 | 56.3 µs | 11.0 µs | 5.1x |
| `exportReportXlsxXmlJson` | 132 | 196.0 µs | 21.2 µs | 9.2x |

Measured with `rust-anything report` on x86_64, 16 cores, Windows: `diff` replays every recorded case, `bench` times them on both sides as callers call them. Reproduce: `rust-anything diff` and `rust-anything bench` in the crate folder.
