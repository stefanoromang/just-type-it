#!/bin/zsh
# Created by Stefano Roman Gunness · MIT License
# Creates a local, self-signed code-signing identity in a private keychain.
# A stable identity lets macOS keep Accessibility permission across rebuilds.
set -eu
set -o pipefail
umask 077
KC="$HOME/Library/Keychains/justtypeit-signing.keychain-db"
PW="justtypeit"
NAME="Just Type It Local Signing"

check_identity() {
  # The local certificate is self-signed. Check for a key pair, not system trust.
  security find-identity -p codesigning "$1" | grep -F "\"$NAME\"" >/dev/null || {
    echo "Expected local signing identity missing in $1; leaving keychain unchanged." >&2
    return 1
  }
}

if [[ -f "$KC" ]]; then
  security unlock-keychain -p "$PW" "$KC"
  check_identity "$KC"
  exit 0
fi

TMP=$(mktemp -d "${KC:h}/.justtypeit-signing.XXXXXXXX")
stage="$TMP/staging.keychain-db"
cleanup() {
  if [[ -f "$stage" ]]; then security delete-keychain "$stage" || :; fi
  rm -rf "$TMP"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
cat > "$TMP/cfg" <<EOF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
EOF
/usr/bin/openssl req -x509 -newkey rsa:2048 -sha256 -nodes -days 3650 -config "$TMP/cfg" -keyout "$TMP/key.pem" -out "$TMP/cert.pem"

security create-keychain -p "$PW" "$stage"
security set-keychain-settings "$stage"
security unlock-keychain -p "$PW" "$stage"
# Import the matching PEMs directly; no PKCS#12 exporter/importer defaults to reconcile.
security import "$TMP/key.pem" -k "$stage" -x -T /usr/bin/codesign >/dev/null
security import "$TMP/cert.pem" -k "$stage" >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$PW" "$stage" >/dev/null
check_identity "$stage"
# Same filesystem: publish only a complete keychain, never replace a concurrent winner.
ln "$stage" "$KC"
security unlock-keychain -p "$PW" "$KC"
echo "Created signing identity: $NAME"
