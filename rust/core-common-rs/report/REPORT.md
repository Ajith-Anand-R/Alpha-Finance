## `core-common-rs` in Rust

![core-common-rs report card](card.svg)

| | |
| --- | --- |
| Unit | `AlphaCommonFacade.java` (Java) |
| Comparison | exact |
| Recorded cases matched | 769 / 772 |
| Speedup, call included | 1.2x slower (geometric mean) |
| Fallback to the original | 0.0% (0 of 772 recorded cases) |
| Switched on | not switched by `enable` |
| End state | not chosen |

Note: error messages not compared: 156 recorded errors checked by class only ('record --messages' compares the text too)

| Function | Cases | Original per call | Rust per call | Speedup |
| --- | ---: | ---: | ---: | ---: |
| `formatInr` | 71 | 1.3 µs | 392 ns | 3.3x |
| `formatInrCompact` | 70 | 1.9 µs | 434 ns | 4.4x |
| `groupIndianDigits` | 60 | 716 ns | 445 ns | left out: cases do not match |
| `parseMoneyPaise` | 62 | 7.5 µs | 401 ns | 19x |
| `moneyPercentageOf` | 58 | 10 ns | 19 ns | 1.9x slower |
| `passesLuhn` | 55 | 9 ns | 140 ns | 15x slower |
| `containsBlockedCredential` | 56 | 1.0 µs | 495 ns | 2.1x |
| `inspectAndRedactJson` | 56 | 1.9 µs | 1.2 µs | 1.6x |
| `fyLabel` | 14 | 52 ns | 208 ns | 4.0x slower |
| `fyStartYear` | 45 | 2.3 µs | 2.3 µs | 1.0x slower |
| `fyQuarter` | 44 | 1.3 µs | 2.3 µs | 1.7x slower |
| `fyForEpochMillis` | 19 | 60 ns | 240 ns | 4.0x slower |
| `formatDisplayDate` | 18 | 120 ns | 273 ns | 2.3x slower |
| `formatShortDate` | 18 | 100 ns | 175 ns | 1.7x slower |
| `formatMonthYear` | 18 | 102 ns | 210 ns | 2.1x slower |
| `monthName` | 15 | 1.2 µs | 1.5 µs | 1.3x slower |
| `localDateStartMillis` | 45 | 1.7 µs | 2.1 µs | 1.3x slower |
| `localDateEndMillis` | 30 | 1.7 µs | 2.4 µs | 1.4x slower |
| `pinLockoutDurationMillis` | 18 | 9 ns | 17 ns | 1.9x slower |

### Remaining differences

| Cases | Id | Difference |
| ---: | --- | --- |
| 3 | `a128aeec` | `groupIndianDigits: return $ (type)` |

Measured with `rust-anything report` on x86_64, 16 cores, Windows: `diff` replays every recorded case, `bench` times them on both sides as callers call them. Reproduce: `rust-anything diff` and `rust-anything bench` in the crate folder.
