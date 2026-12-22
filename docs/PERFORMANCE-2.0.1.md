# Just Type It 2.0.1: writing performance

Compared with 2.0.0 (`d666bc0`), this patch removes repeated work when splitting a draft into words on Mac and locating suggestions in the original editor text on Windows. It does not change proofreading rules, AI prompts, check frequency, themes, or saved documents.

| Measured workload | 2.0.0 median | 2.0.1 median | What was checked |
|---|---:|---:|---|
| Mac: 90 passes over seven word-splitting fixtures | 113.26 ms | 108.05 ms | Same words, order and UTF-16 ranges, including emoji and combining marks |
| Windows core on macOS: check one mixed-language document, then map 112 suggestion ranges 900 times in LF and CRLF text | 817.3 ms | 338.9 ms | Same suggestion fingerprint and offset sum; independent offset oracle across 3,324 input cases |

**Native Windows result:** On the same [Windows Server 2025 runner](https://github.com/stefanoromang/just-type-it/actions/runs/50989334689), the offset-mapping loop fell from **1,076.10 ms to 244.45 ms** (4.40×). The whole benchmark process, including startup and checking the document, fell from **1,365.55 ms to 540.76 ms** (2.53×). Each median is from six interleaved measured pairs after a warmup pair; both versions produced the same output in every pair. This is not a measurement of the time to repaint a window.

**Delivery verification:** [Mac CI](https://github.com/stefanoromang/just-type-it/actions/runs/50989317934) and [Windows CI, packages and per-user Setup rehearsals](https://github.com/stefanoromang/just-type-it/actions/runs/50989317897) passed for `5f5213b`. The Mac app was installed as 2.0.1 (14); the 2.0.1 setup and portable ZIP were downloaded from that Windows run. On Mac, all 165 rule-output lines across six English/Spanish fixture files matched the installed 2.0.0 output. The production release feed was not published.

**Method:** Fast Anything 3.2.0, Release builds on an Apple M5 Max. The Mac trial reused the string's Foundation representation across matches instead of bridging it for every word. Seven paired samples gave a 1.048× speedup (95% interval 1.034–1.076×). The Windows core used .NET's carriage-return search to skip spans that need no newline adjustment. Eleven samples gave a 2.41× speedup (95% interval 2.24–2.66×). These numbers include benchmark process startup but exclude compilation. They measure the specified workloads, not the whole app or AI response latency.

**Reproduce:** run `python3 Tests/performance/mac/compare.py` from a checkout containing `d666bc0`; for Windows run the **Windows performance comparison** workflow on `main`. It builds the same harness against both revisions and compares outputs and interleaved timings on the same Windows runner. Fast Anything sessions: Mac `mxybb57e-0f92dba684`, Windows core `mxybbp7p-74073cf06e`, attempt `a1` for both.
