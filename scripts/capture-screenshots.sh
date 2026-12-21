#!/bin/zsh
# Native UI captures using isolated synthetic documents, never the user's saved writing.
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
mkdir -p docs/screenshots
BIN=.build/release/JustTypeIt
# Keep historical release screenshots intact when capturing the new workspace.
for theme in light dark sr-light sr-dark; do
  "$BIN" --self-test --upgrade-ui --main-window "--$theme" --screen-output "$PWD/docs/screenshots/desktop-2-$theme.png"
done
