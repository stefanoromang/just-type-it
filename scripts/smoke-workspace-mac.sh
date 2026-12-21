#!/bin/bash
# Run AFTER integration/build. Never build, install, open a document or send global keys.
set -eu
cd "$(dirname "$0")/.."
bin=${1:-.build/release/JustTypeIt}
[[ -x "$bin" ]] || { echo "Missing integrated executable: $bin" >&2; exit 2; }
# Older executables ignore unknown flags and may activate their window. Reject before launch.
LC_ALL=C grep -aqF 'WORKSPACE-SMOKE-v1' "$bin" || { echo 'Integrated smoke harness missing; rebuild first.' >&2; exit 2; }
base="${TMPDIR:?}/opencode"
mkdir -p "$base"
home=$(mktemp -d "$base/jti-workspace.XXXXXXXX")
trap 'rm -rf -- "$home"' EXIT
for lang in en es; do
    for theme in light dark; do
        run="$home/$lang-$theme"
        mkdir -p "$run/Library/Application Support"
        echo "Testing workspace: $lang, $theme"
        HOME="$run" CFFIXED_USER_HOME="$run" JTI_SMOKE_HOME="$run" "$bin" \
            --self-test --upgrade-ui --main-window --workspace-smoke --"$theme" --locale "$lang"
    done
done
