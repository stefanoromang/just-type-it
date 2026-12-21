#!/bin/zsh
# Run on the publisher's Mac, on a clean release tag. Creates files locally; never publishes.
set -euo pipefail
cd "${0:A:h:h}"
: "${MAC_SIGN_IDENTITY:?Developer ID Application identity required}" "${MAC_TEAM_ID:?expected publisher Team ID required}" "${NOTARY_PROFILE:?notarytool keychain profile required}"
[[ "$MAC_TEAM_ID" =~ '^[A-Z0-9]{10}$' ]] || exit 2
[[ -z $(git status --porcelain) ]] || { echo 'Release requires a clean checkout.' >&2; exit 1; }
./build-app.sh --release
app='build/Just Type It.app'
info="$app/Contents/Info.plist"
version=$(plutil -extract CFBundleShortVersionString raw "$info")
number=$(plutil -extract CFBundleVersion raw "$info")
[[ $(git describe --tags --exact-match) == "v$version" && $(uname -m) == arm64 ]] || { echo 'Use the matching version tag on Apple silicon.' >&2; exit 1; }
tools=.build/artifacts/sparkle/Sparkle/bin
[[ $("$tools/generate_keys" --account just-type-it-releases -p) == $(plutil -extract SUPublicEDKey raw "$info") ]] || { echo 'Sparkle publisher key does not match this build.' >&2; exit 1; }
mkdir -p dist
out="dist/mac-$version-$number"
[[ ! -e "$out" ]] || { echo "$out already exists; refusing to overwrite." >&2; exit 1; }
tmp=$(mktemp -d dist/.mac-release.XXXXXXXX); trap 'rm -rf "$tmp"' EXIT
zip="$tmp/JustTypeIt-$version-mac-arm64.zip"
ditto -c -k --keepParent "$app" "$zip"
xcrun notarytool submit "$zip" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$app"
xcrun stapler validate "$app"
spctl --assess --type execute "$app"
rm "$zip"; ditto -c -k --keepParent "$app" "$zip"
# Verify the actual distributable, not just the tree it came from, before signing its feed.
mkdir "$tmp/verify"; ditto -x -k "$zip" "$tmp/verify"
unpacked="$tmp/verify/Just Type It.app"
codesign --verify --deep --strict -R="identifier \"com.stefano.justtypeit\" and anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = \"$MAC_TEAM_ID\"" "$unpacked"
xcrun stapler validate "$unpacked"; spctl --assess --type execute "$unpacked"
rm -rf "$tmp/verify"
"$tools/generate_appcast" --account just-type-it-releases --maximum-deltas 0 -o "$tmp/stable.xml" --download-url-prefix "https://github.com/stefanoromang/just-type-it/releases/download/v$version/" "$tmp"
"$tools/sign_update" --account just-type-it-releases --verify "$tmp/stable.xml"
sig=$(xmllint --xpath 'string(//enclosure/@*[local-name()="edSignature"])' "$tmp/stable.xml")
"$tools/sign_update" --account just-type-it-releases --verify "$zip" "$sig"
mv "$tmp" "$out"
echo "Prepared $out; no upload or feed change made."
