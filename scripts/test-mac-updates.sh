#!/bin/zsh
# Disposable signed NEWER archive and feed; no release secrets, no installed app touched.
set -euo pipefail
cd "${0:A:h:h}"
tools="$PWD/.build/artifacts/sparkle/Sparkle/bin"
app='build/Just Type It.app'; info="$app/Contents/Info.plist"
"$app/Contents/MacOS/JustTypeIt" --self-test --update-save
value() { plutil -extract "$1" raw "$info"; }
[[ $(value SUScheduledCheckInterval) == 604800 && $(value SUSignedFeedFailureExpirationInterval) == 0 ]]
for k in SURequireSignedFeed SURequireFeedBundleIdentifier SUVerifyUpdateBeforeExtraction SUEnableAutomaticChecks SUAutomaticallyUpdate; do [[ $(value "$k") == true ]]; done
[[ $(value SUFeedURL) == 'https://raw.githubusercontent.com/stefanoromang/just-type-it/mac-updates/stable.xml' ]]
tmp=$(mktemp -d "$PWD/build/.update-fixture.XXXXXXXX"); trap 'rm -rf "$tmp"' EXIT; umask 077
swift -e 'import CryptoKit; import Foundation; let k = Curve25519.Signing.PrivateKey(); try k.rawRepresentation.base64EncodedData().write(to: URL(fileURLWithPath: CommandLine.arguments[1])); print(k.publicKey.rawRepresentation.base64EncodedString())' "$tmp/key" > "$tmp/pub"
mkdir "$tmp/out"; ditto "$app" "$tmp/Fixture.app"
p="$tmp/Fixture.app/Contents/Info.plist"; number=$(( $(value CFBundleVersion) + 1 ))
plutil -replace CFBundleVersion -string "$number" "$p"
fixture_id="org.example.jti.fixture.$(uuidgen)"
plutil -replace CFBundleIdentifier -string "$fixture_id" "$p"
plutil -replace SUPublicEDKey -string "$(cat "$tmp/pub")" "$p"
codesign -fs - "$tmp/Fixture.app"
ditto -c -k --keepParent "$tmp/Fixture.app" "$tmp/out/fixture.zip"
cache="$HOME/Library/Caches/Sparkle_generate_appcast/$(shasum -a 256 "$tmp/out/fixture.zip" | cut -d' ' -f1)"
[[ ! -e "$cache" ]]; trap 'rm -rf "$tmp" "$cache"; defaults delete "$fixture_id" 2>/dev/null || true' EXIT
"$tools/generate_appcast" --ed-key-file "$tmp/key" --maximum-deltas 0 -o "$tmp/out/stable.xml" --download-url-prefix https://example.invalid/ "$tmp/out"
feed="$tmp/out/stable.xml"; zip="$tmp/out/fixture.zip"
[[ $(xmllint --xpath 'string(//*[local-name()="version"])' "$feed") == "$number" ]]
[[ $(xmllint --xpath 'string(//*[local-name()="bundleIdentifier"])' "$feed") == "$fixture_id" ]]
sig=$(xmllint --xpath 'string(//enclosure/@*[local-name()="edSignature"])' "$feed")
clang -fobjc-arc -framework Cocoa -F .build/release -framework Sparkle -Wl,-rpath,"$PWD/.build/release" Tests/mac-update-probe.m -o "$tmp/probe"
python3 - "$tmp" "$number" <<'PY'
from functools import partial
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from pathlib import Path
import subprocess, sys, threading
root = Path(sys.argv[1]).resolve(); host = root / 'Fixture.app'; number = int(sys.argv[2])
with ThreadingHTTPServer(('127.0.0.1', 0), partial(SimpleHTTPRequestHandler, directory=root/'out')) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    def probe(file, expected):
        subprocess.run([root/'probe', host, f'http://127.0.0.1:{server.server_port}/{file}', expected], check=True, timeout=20)
    for installed, expected in [(number, 'none'), (number+1, 'none'), (number-1, str(number))]:
        subprocess.run(['plutil', '-replace', 'CFBundleVersion', '-string', str(installed), host/'Contents/Info.plist'], check=True)
        subprocess.run(['codesign', '-fs', '-', host], check=True)
        probe('stable.xml', expected)
    xml = (root/'out/stable.xml').read_bytes()
    (root/'out/invalid.xml').write_bytes(xml.replace(b'example.invalid', b'changed.invalid'))
    probe('invalid.xml', 'invalid')
    server.shutdown()
probe('stable.xml', 'offline')
PY
verify() { "$tools/sign_update" --ed-key-file "$tmp/key" --verify "$@"; }
verify "$feed"; verify "$zip" "$sig"
printf x >> "$zip"; if verify "$zip" "$sig"; then exit 1; fi
sed -i '' 's/example.invalid/changed.invalid/' "$feed"; if verify "$feed"; then exit 1; fi
mkdir "$tmp/old" "$tmp/new"; touch "$tmp/old/original" "$tmp/new/update"
swift scripts/swap-mac-bundles.swift "$tmp/new" "$tmp/old"; [[ -f "$tmp/old/update" ]]
swift scripts/swap-mac-bundles.swift "$tmp/new" "$tmp/old"; [[ -f "$tmp/old/original" ]]
echo 'PASS: weekly settings, opt-out, newer-only signed feed, offline and tamper rejection, atomic swap and rollback.'
