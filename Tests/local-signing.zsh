#!/bin/zsh
# Exercise the native importer without touching the installed app or its identity.
set -eu
script=${0:A:h:h}/scripts/make-signing-identity.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/local-signing.XXXXXXXX")
export HOME="$work/home" TMPDIR="$work/tmp" LC_ALL=C
mkdir -p "$HOME/Library/Keychains" "$TMPDIR" "$work/bin"
kc="$HOME/Library/Keychains/justtypeit-signing.keychain-db"
trap '[[ ! -f "$kc" ]] || /usr/bin/security delete-keychain "$kc"; rm -rf "$work"' EXIT

# Fail after import; retry must start from a clean slate.
cat > "$work/bin/security" <<'SH'
#!/bin/sh
if [ "$1" = set-key-partition-list ]; then exit 42; fi
exec /usr/bin/security "$@"
SH
chmod +x "$work/bin/security"
failure=0
PATH="$work/bin:$PATH" "$script" || failure=$?
[[ "$failure" == 42 ]] || { echo "Expected injected failure, got $failure" >&2; exit 1; }
[[ ! -e "$kc" ]] || { echo 'Failed setup published a partial keychain' >&2; exit 1; }
[[ -z "$(ls -A "${kc:h}")" ]]

# An incomplete keychain from an older build belongs to its owner, not this script.
/usr/bin/security create-keychain -p justtypeit "$kc"
inode=$(stat -f %i "$kc")
if "$script"; then echo 'Accepted an empty keychain' >&2; exit 1; fi
[[ "$(stat -f %i "$kc")" == "$inode" ]]
/usr/bin/security delete-keychain "$kc"

"$script"
before=$(/usr/bin/security find-certificate -p "$kc")
"$script"
[[ "$before" == "$(/usr/bin/security find-certificate -p "$kc")" ]]
cp /usr/bin/true "$work/probe"
/usr/bin/codesign --force --timestamp=none --keychain "$kc" --sign 'Just Type It Local Signing' "$work/probe"
/usr/bin/codesign --verify --strict "$work/probe"
[[ -z "$(ls -A "$TMPDIR")" ]]
