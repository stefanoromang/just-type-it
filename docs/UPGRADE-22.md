# 22 focused upgrade cycles — version 1.7

Baseline: 1.6.1. Scope: Mac and Windows writing assistant; no new dependency, cloud service, account system or browser extension.

Each cycle adds one user-visible capability, improves its connected workflow, and has a regression/behavior check. The list below is the execution plan, not a claim that unfinished checks passed. Final evidence and limitations are recorded below when available.

| Cycle | Addition | Connected improvement | Check |
|---|---|---|---|
| 1 | Empathetic rewrite | Preserve meaning without inventing apologies or promises | Real Mac AI output + Windows prompt/availability test |
| 2 | Direct rewrite | Clear requests without removing courtesy | Real Mac AI output + Windows prompt test |
| 3 | Email subject line | Single-line result, no invented deadlines | Real Mac AI output + single-line test |
| 4 | Extract action items | Bullet tasks from supplied text, no invented owners | Real Mac AI output + prompt test |
| 5 | Follow-up message | Use only stated facts and avoid fake prior contact | Real Mac AI output + prompt test |
| 6 | Polite decline | No invented reason, no false commitment | Real Mac AI output + prompt test |
| 7 | Executive summary | Decision-first concise format | Real Mac AI output + prompt test |
| 8 | Meeting agenda | Topics grounded in supplied material | Real Mac AI output + prompt test |
| 9 | Spanish attachment reminder | Detect Spanish attachment mentions alongside English | Positive/negative bilingual warning tests |
| 10 | Placeholder reminder | Warn about unfinished template fields, not Markdown links | Placeholder and benign-bracket tests |
| 11 | Ambiguous numeric-date reminder | Flag ambiguous day/month ordering without rewriting dates | Ambiguous/unambiguous date tests |
| 12 | Spanish harsh-tone reminder | Whole-phrase matching; avoid substring false alarms | Spanish and neutral-message tests |
| 13 | Promised-link reminder | Remind only when a link is promised but absent | Promise/link/negation tests |
| 14 | Long-paragraph coach | Suggest paragraph breaks without claiming a grammar error | Long/short paragraph tests |
| 15 | Search suggestions | Filter original text, proposed fix, title and explanation locally | Query/filter tests |
| 16 | Priority ordering | Correctness first, stable document order within priority | Stable sort tests |
| 17 | Correctness-only focus | Consistent filtering in editor and live checker | Policy/routing tests |
| 18 | AI-only view | Distinguish AI from deterministic suggestions | Source-filter tests |
| 19 | Fix correctness only | Batch fixes honor visible scope and skip stale/overlapping edits | Batch safety tests |
| 20 | Next/previous suggestion navigation | Wrap safely, keyboard access, empty-list handling | Navigation tests |
| 21 | Copy an individual correction | No accidental document edit; distinguish deletion suggestions | Copy-text tests + native UI control |
| 22 | Preserve details in rewrites | Optional protection for numeric details, links and email addresses; translation remains protected | Guardrails, preference round-trip, real AI sample |

## Results

Implemented all 22 numbered capabilities on Mac and Windows. Tests are not the same as 22 independent production releases: these are focused, connected additions delivered together as 1.7.

- Mac `--self-test --upgrade-22`: all 22 cycle checks pass, plus subject-line normalization, stale/duplicate batch safety and saved preference checks.
- Windows engine suite: **107 passing tests**, including an explicit test for each cycle, request/response tests for all eight new actions using a fake local Ollama server, CRLF navigation and protected-detail rejection tests. The fake server checks integration, not language quality.
- Real Apple Intelligence samples for all eight new actions and a Spanish email subject passed output/content checks. Observed sample generation times were about 0.18–0.72 seconds. These are sample latencies, not guarantees.
- Manual output inspection found a summary adding an inferred risk and a direct action returning a label rather than a sentence. Instructions were tightened and samples re-run. AI can still change meaning or add unsupported wording; keyword/format tests do not establish semantic correctness for arbitrary inputs.
- Existing corpora remain required: English 64/64 and 46/46, Spanish 38/38, correct-writing false-alarm sets, Outlook regression fixtures, shared-rule export synchronization.
- No new dependencies or network services. Seven default buttons remain unchanged; additional modes stay under More styles to avoid crowding the panel.
- Mac native suggestion panel rendered and visually checked in both light and dark appearances at 390 × 700 points. Accessibility search control was exercised: entering a query changed the visible suggestion list. This is a targeted UI check, not an exhaustive accessibility certification.
- A real protected rewrite retained `A729` and `24.99`. Added rejection tests for changed ID letters and changed decimal formatting, not merely digit counts. This does not prevent semantic errors.

### Publication / runner limitation

The repository update was pushed successfully. GitHub refused a manual workflow dispatch with **HTTP 422: Actions has been disabled for this user**. The repository's workflow definitions are active, but the account-level restriction prevents new Mac/Windows CI runs. No attempt was made to change billing, account settings or bypass that restriction.

Consequently, the new Windows native editor runtime checks were added but **not executed on Windows** in this release. The 107 cross-platform engine tests, Windows release build, self-contained Windows publish, Mac native rendering checks and real Mac AI checks ran locally. A Windows x64 portable package was built locally and is the available Windows 1.7 download; there is **no new Windows setup installer** until a working Windows packaging runner is available. Do not mistake old-version setup assets for version 1.7.

### Performance and connected maintenance

Live tone analysis now runs only when text changes, rather than every accessibility poll. Windows no longer rewrites an unchanged draft on preference changes; file writes use an atomic rename. Suggestion controls are disposed on rebuild and underline fonts are reused. Mac pending AI work is cancelled immediately on document edits/switches. Rewrite action lists and result previews have bounded scrolling.

The observed warmed Mac benchmark during development was about 1 ms for a short email, 4 ms for a page, 15 ms for a 2,800-word document, and 19 ms for a pause after appending text. This is not a controlled before/after hardware comparison or a competitor benchmark.

### Coverage limitations

- Final unattended live tests were disrupted by focus switching to Outlook. They are not counted as passed. Previous 1.6.1 cross-app evidence remains documented separately; pure logic and CI checks do not prove every field works in 1.7.
- Native Windows UI is built but its new runtime checks could not run because GitHub Actions is disabled for this account. Those checks instantiate the actual editor, search suggestions, apply a scoped correctness fix, navigate, and filter deterministic suggestions out of AI-only view. Local Windows model generation was exercised with a fake server; real AI generation was checked on Mac. No physical Windows screen review was done.
- AI-only is a view of suggestions currently returned. It may be empty if AI is disabled/unavailable or sees no additional corrections.
- Pre-send reminders cannot inspect sent attachments or infer date intent. They do not send messages, silently change dates or block sending.
- Optional detail protection deliberately preserves numeric formatting and ID letters, so a valid localization/reordering can be rejected. Names and meaning still need human review.
- No market-wide superiority claim, exhaustive external-app audit or guarantee of perfect grammar is justified by these tests.

## Honest comparison

Competitors already offer tone changes, summaries and translations. This update targets a compact, private/local workflow and verified safety/performance improvements. It does not establish market-wide superiority or perfect linguistic accuracy.
