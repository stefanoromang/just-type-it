# Version 1.8 — interface and editor logic

## Scope

Improved the existing native Mac/Windows apps, not a new web shell. No dependency or cloud service added. Existing documents and preferences remain in their existing format. Installed Mac version before work: 1.7.

## Interface

- Writing review header, wrapping category filters with live issue counts, search with clear action, compact navigation, and one Review options menu instead of multiple checkbox rows.
- Explicit empty/search-filtered states with reset actions. Counts are calculated from current issues, not delayed document metrics.
- Correction cards show the fix first. Explanation is a native labelled button, rather than relying on a clickable generic container. Correction controls use readable primary text on subtle category backgrounds.
- Main editor title and action bar split into separate rows. Tool labels no longer wrap/truncate at the tested width. Status messages are visible and dismissible.
- Original selection and diff collapse within Rewrite; the actual editable result takes priority. Copy feedback resets when text changes.
- Windows review controls are grouped, cards use quieter colors, and batch edits use the editor replacement path so undo is retained. Windows native visual/runtime verification is subject to the runner limitation below.

## Logic fixes

- A suggestion with no replacement is a hint, not a request to delete its text. Acceptance now requires an explicit replacement (an explicitly empty replacement is still a deletion).
- Range validation is overflow-safe. A view whose text differs from the model is never overwritten by an outdated fix.
- Successful corrections update model/view immediately and are counted once. Rejected or stale suggestions do not increase acceptance counts.
- Native undo verified after correction. Correctness-only batches use the same acceptance path and grouped undo.
- AI results carry an edit revision and request identity. They cannot attach after a document change or an edit-away/edit-back sequence. The matching request alone clears its progress state.
- Current suggestion navigation survives rechecks where the same issue still exists. Search/source filters also control editor underlines.
- Immediate save cancels an older delayed save. Installer requests a normal app quit so termination can flush documents; it aborts rather than force-kill if the app does not exit.
- Pre-send empty-state text no longer claims attachments or grammar have been verified perfectly.

## Evidence

- Mac editor logic checks: no-fix deletion rejection, invalid range rejection, immediate model/view synchronization, acceptance count, stale edits, native undo, diverged view protection, filter reset, invalid substring boundaries: passed locally.
- All 22 numbered upgrade regressions pass. English error corpora 64/64 + 46/46 and Spanish 38/38 pass; correct-writing sets have no correctness flags. Outlook compatibility fixtures 5/5; shared rules unchanged and synchronized.
- Windows cross-platform engine tests: 108 passing locally. Windows release build succeeds without warnings. Added batch-undo runtime coverage remains unrun on Windows until a runner is available.
- Native Mac suggestion UI rendered and reviewed in light/dark. Main editor and generated Rewrite preview rendered. Accessibility automation entered search text and clicked the actual correction button, verifying the correct phrase changed. Real AI actions, Spanish subject and protected details passed sample tests. A real in-flight AI response was rejected after edit-away/edit-back.
- Live Word and Chrome plain text/search/rich text: focused text read, automatic underline, badge, clicked suggestion, and targeted correction all passed. Live typing: seven checks passed. AI-only Chrome correction passed on repeat; one run underlined but failed to open/apply its card, so cross-app behavior is not perfectly reliable.
- Warmed Mac benchmark sample: short email ~1 ms, page ~5 ms, 2,800-word document ~18 ms, typing pause ~23 ms. Hardware, cold dictionaries, local models and host apps affect timing; these are not end-to-end latency guarantees.

## Publication limits

GitHub Actions was rechecked during publication: manual dispatch returned **HTTP 422: Actions has been disabled for this user**. No CI success or Windows native runtime pass is claimed for 1.8. The locally built self-contained Windows x64 portable ZIP is available; no 1.8 setup EXE exists. Existing setup installers are not the new version. Repository source and the installed, locally signed Mac app were updated successfully.

No exhaustive all-app compatibility check, Windows physical-screen review, accessibility certification, semantic AI proof, or guarantee of perfect grammar was performed. Sensitive writing and translations need human review.
