# Desktop 2.0.0 (13) · local verification

This is a local development build. The installed Mac app was opened and its Settings window exercised. The Windows x64 app was cross-built on macOS. Neither a public 2.0 release nor a production update feed was published.

| Area | Evidence | Limit |
|---|---|---|
| Integrity | Verified the installed Mac bundle signature, version, 604800-second check interval and bundled transparent logo. Verified the Windows portable ZIP contents. | A fresh Windows installation was not exercised. |
| Design | Native Mac [light](docs/screenshots/desktop-2-light.png) and [dark](docs/screenshots/desktop-2-dark.png) captures show the draft beside actionable suggestions. Corrected the dark sidebar label contrast after visual review. | Windows visual fit and high-DPI rendering need a Windows desktop. |
| Effects | System appearance and native interactions are used. Focus-mode enter/exit retained the Mac text view and draft. | No assertion of pixel-identical behavior to Grammarly or of complete assistive-technology coverage. |
| Details | English/Spanish choice persisted independently of the writing languages. Icon transparency verified in the PNG and ICO. Native help describes local controls. | [Language coverage](docs/INTERFACE-LANGUAGE.md) is partial. Account-gated Grammarly features were not inspected. |
| Functionality | Windows Release build: zero warnings/errors; 187 .NET tests passed. Mac editor undo, focus, size, writing activity, sentence grouping and release regressions passed. In the installed foreground app, Settings opened and closed by keyboard, and Return dismissed the Goals sheet. English error fixtures: 64/64 and 46/46; Spanish: 38/38; Outlook fixtures: 5/5. | Not an evaluation of general accuracy or superiority. |
| Security and updates | Signed newer Mac fixture selected; altered archive/feed rejected; last-edit saving, failed-write handling and atomic swap/rollback checked. Windows feed tests exercised publisher signature, package length/digest and version ordering. | Public signed feeds and an end-to-end upgrade between actual distribution packages are outstanding. Windows auto-install is for eligible per-user Setup installations, not portable copies. |

Release and opt-out procedures: [macOS](docs/MAC-UPDATES.md), [Windows](windows/UPDATES.md).

**Mac workspace smoke:** The integrated release executable passed 40/40 runs without retries: 10 each for English/light, English/dark, Spanish/light and Spanish/dark. The 720 checks included correction, undo, keyboard typing, newline insertion, exiting focus mode without replacing the editor, and reading both synthetic drafts back from disk after autosave. The isolated harness dismissed Goals through its accessibility action; Return dismissing Goals was verified separately in the installed foreground app. These checks do not certify full keyboard traversal. Reproduce with `scripts/smoke-workspace-mac.sh .build/release/JustTypeIt` after a release build.
