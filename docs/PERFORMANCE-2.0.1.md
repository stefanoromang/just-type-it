# Just Type It 2.0.1: writing performance

Compared with 2.0.0 (`d666bc0`), this patch removes repeated work when splitting a draft into words on Mac and locating suggestions in the original editor text on Windows. It does not change proofreading rules, AI prompts, check frequency, themes, or saved documents.

| Measured workload | 2.0.0 median | 2.0.1 median | What was checked |
|---|---:|---:|---|
| Mac: 90 passes over seven word-splitting fixtures | 113.26 ms | 108.05 ms | Same words, order and UTF-16 ranges, including emoji and combining marks |
| Windows core on macOS: check one mixed-language document, then map 112 suggestion ranges 900 times in LF and CRLF text | 817.3 ms | 338.9 ms | Same suggestion fingerprint and offset sum; independent offset oracle across 3,324 input cases |

**Method:** Fast Anything 3.2.0, Release builds on an Apple M5 Max. The Mac trial reused the string's Foundation representation across matches instead of bridging it for every word. Seven paired samples gave a 1.048× speedup (95% interval 1.034–1.076×). The Windows core used .NET's carriage-return search to skip spans that need no newline adjustment. Eleven samples gave a 2.41× speedup (95% interval 2.24–2.66×). These numbers include benchmark process startup but exclude compilation. They measure the specified workloads, not the whole app or AI response latency.

**Reproduce:** run `python3 Tests/performance/mac/compare.py` from a checkout containing `d666bc0`; for Windows run the **Windows performance comparison** workflow on `main`. It builds the same harness against both revisions and compares outputs and interleaved timings on the same Windows runner. Fast Anything sessions: Mac `mxybb57e-0f92dba684`, Windows core `mxybbp7p-74073cf06e`, attempt `a1` for both.
