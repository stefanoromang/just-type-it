#!/bin/zsh
# Builds "Just Type It.app" and installs it to ~/Applications.
# Created by Stefano Roman Gunness · MIT License
set -eu
cd "$(dirname "$0")"

MODE=${1:---install}
[[ "$MODE" == --install || "$MODE" == --build-only || "$MODE" == --release ]] || { echo 'Use --install, --build-only or --release' >&2; exit 2; }
swift build --force-resolved-versions -c release

APP="build/Just Type It.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/JustTypeIt "$APP/Contents/MacOS/JustTypeIt"
mkdir "$APP/Contents/Frameworks"
ditto .build/release/Sparkle.framework "$APP/Contents/Frameworks/Sparkle.framework"
cp .build/artifacts/sparkle/Sparkle/LICENSE "$APP/Contents/Resources/Sparkle-LICENSE.txt"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Just Type It</string>
  <key>CFBundleDisplayName</key><string>Just Type It</string>
  <key>CFBundleIdentifier</key><string>com.stefano.justtypeit</string>
  <key>CFBundleExecutable</key><string>JustTypeIt</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>2.0.0</string>
  <key>CFBundleVersion</key><string>13</string>
  <key>SUFeedURL</key><string>https://raw.githubusercontent.com/stefanoromang/just-type-it/mac-updates/stable.xml</string>
  <key>SUPublicEDKey</key><string>CQMmvGLGLvaPlA3bsvr58bT3ahJF5KpnHkppDSMJFuY=</string>
  <key>SURequireSignedFeed</key><true/>
  <key>SURequireFeedBundleIdentifier</key><true/>
  <key>SUSignedFeedFailureExpirationInterval</key><integer>0</integer>
  <key>SUVerifyUpdateBeforeExtraction</key><true/>
  <key>SUEnableAutomaticChecks</key><true/>
  <key>SUAutomaticallyUpdate</key><true/>
  <key>SUScheduledCheckInterval</key><integer>604800</integer>
  <key>NSHumanReadableCopyright</key><string>© 2026 Stefano Roman Gunness. MIT License.</string>
  <key>LSMinimumSystemVersion</key><string>26.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSAppleEventsUsageDescription</key><string>Just Type It pastes corrected text back into the app you are using.</string>
  <key>NSServices</key>
  <array>
    <dict>
      <key>NSMenuItem</key><dict><key>default</key><string>Check with Just Type It</string></dict>
      <key>NSMessage</key><string>checkText</string>
      <key>NSPortName</key><string>Just Type It</string>
      <key>NSSendTypes</key><array><string>NSStringPboardType</string><string>public.utf8-plain-text</string></array>
    </dict>
  </array>
</dict>
</plist>
PLIST

swift scripts/make-icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns
cp build/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp assets/brand/app-icon.png "$APP/Contents/Resources/BrandLogo.png"
cp Sources/JustTypeIt/interface-es.json "$APP/Contents/Resources/interface-es.json"

# Sign with a stable local identity so macOS keeps the Accessibility permission across rebuilds.
if [[ "$MODE" == --release ]]; then
  [[ "${MAC_SIGN_IDENTITY:?Developer ID Application identity required}" == 'Developer ID Application: '* ]] || exit 2
  identity="$MAC_SIGN_IDENTITY"
  common=(--timestamp --options runtime)
elif [[ "$MODE" == --build-only && "${GITHUB_ACTIONS:-}" == true ]]; then
  # Disposable CI fixture: do not provision a persistent user identity on a hosted runner.
  identity=-
  common=(--options runtime)
else
  ./scripts/make-signing-identity.sh >/dev/null
  identity='Just Type It Local Signing'
  common=(--options runtime --keychain "$HOME/Library/Keychains/justtypeit-signing.keychain-db")
fi
cat > build/entitlements.plist <<'ENT'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>com.apple.security.automation.apple-events</key><true/>
</dict></plist>
ENT
framework="$APP/Contents/Frameworks/Sparkle.framework"
for nested in "$framework"/Versions/B/XPCServices/*.xpc "$framework/Versions/B/Autoupdate" "$framework/Versions/B/Updater.app" "$framework"; do
  codesign --force "${common[@]}" --preserve-metadata=entitlements --sign "$identity" "$nested"
done
if [[ "$MODE" != --release ]]; then
  # A self-signed identity has no Apple Team ID. Limit local library loads to system code and this exact signed Sparkle slice.
  hash=$(codesign -dvvv --arch arm64 "$framework" 2>&1 | sed -n 's/^CDHash=//p')
  [[ "$hash" =~ '^[a-f0-9]{40}$' ]] || exit 1
  cat > build/local-library-constraint.plist <<PLIST
<plist version="1.0"><dict><key>\$or</key><dict><key>validation-category</key><integer>1</integer><key>cdhash</key><data>$(echo -n "$hash" | xxd -r -p | base64)</data></dict></dict></plist>
PLIST
  /usr/libexec/PlistBuddy -c 'Add :com.apple.security.cs.disable-library-validation bool true' build/entitlements.plist
  common+=(--enforce-constraint-validity --library-constraint build/local-library-constraint.plist)
fi
codesign --force "${common[@]}" --entitlements build/entitlements.plist --sign "$identity" --identifier com.stefano.justtypeit "$APP"
codesign --verify --deep --strict "$APP"
"$APP/Contents/MacOS/JustTypeIt" --self-test --update-save
[[ "$MODE" == --install ]] || { echo "Built: $APP"; exit 0; }

mkdir -p ~/Applications
dest="$HOME/Applications/Just Type It.app"
stage=$(mktemp -d "$HOME/Applications/.justtypeit.XXXXXXXX")
keep_stage=0
trap 'if (( keep_stage )); then echo "Previous bundle retained at: $stage" >&2; else rm -rf "$stage"; fi' EXIT
ditto "$APP" "$stage/Just Type It.app"
codesign --verify --strict --deep "$stage/Just Type It.app"
if pgrep -x JustTypeIt >/dev/null; then
  # Ask AppKit to quit so pending documents are saved before replacing the executable.
  osascript -e 'tell application id "com.stefano.justtypeit" to quit' >/dev/null
  for attempt in {1..50}; do
    if ! pgrep -x JustTypeIt >/dev/null; then break; fi
    sleep 0.1
  done
  if pgrep -x JustTypeIt >/dev/null; then
    echo "Just Type It is still running; installation stopped without replacing it."
    exit 1
  fi
fi
if [[ -e "$dest" ]]; then
  # Same-volume RENAME_SWAP leaves the previous signed bundle at the staging path atomically.
  swift scripts/swap-mac-bundles.swift "$stage/Just Type It.app" "$dest"
  keep_stage=1
  if ! codesign --verify --strict --deep "$dest"; then
    swift scripts/swap-mac-bundles.swift "$stage/Just Type It.app" "$dest"
    keep_stage=0
    exit 1
  fi
  keep_stage=0
else
  mv "$stage/Just Type It.app" "$dest"
fi
rm -rf "$APP"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f ~/Applications/"Just Type It.app" >/dev/null 2>&1 || true
echo "Installed: ~/Applications/Just Type It.app"
