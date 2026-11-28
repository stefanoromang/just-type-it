#!/bin/zsh
# Native UI captures using isolated synthetic documents, never the user's saved writing.
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
mkdir -p docs/screenshots
BIN=.build/release/JustTypeIt
"$BIN" --self-test --upgrade-ui --main-window --dark --screen-output "$PWD/docs/screenshots/workspace-dark.png"
"$BIN" --self-test --upgrade-ui --main-window --light --screen-output "$PWD/docs/screenshots/workspace-light.png"
"$BIN" --self-test --upgrade-ui --rewrite-panel --dark --generate-preview --screen-output "$PWD/docs/screenshots/rewrite-preview.png"
"$BIN" --self-test --upgrade-ui --main-window --dark --focus-view --screen-output "$PWD/docs/screenshots/focus-writing.png"
"$BIN" --self-test --upgrade-ui --story --dark --screen-output "$PWD/docs/screenshots/story-behind-it.png"
