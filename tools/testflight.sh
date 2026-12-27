#!/bin/bash
# Build a signed archive. Only --upload submits the binary to App Store Connect.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${APPLE_TEAM_ID:?Set APPLE_TEAM_ID for the signing team}"
case "${1:-}" in ""|--upload) ;; *) echo 'usage: tools/testflight.sh [--upload]' >&2; exit 2;; esac
"${PYTHON:-python3}" tools/build_ios.py
out="$(mktemp -d "$PWD/build/testflight.XXXXXX")"
archive="$out/MidnightMartBeep.xcarchive"
echo "Archive: $archive"
xcodebuild -project build/ios/MidnightMartBeep.xcodeproj -scheme MidnightMartBeep \
    -configuration Release -destination 'generic/platform=iOS' -allowProvisioningUpdates \
    -derivedDataPath "$PWD/build/ios-derived" -archivePath "$archive" \
    DEVELOPMENT_TEAM="$APPLE_TEAM_ID" CODE_SIGN_STYLE=Automatic archive
codesign --verify --deep --strict "$archive/Products/Applications/MidnightMartBeep.app"
if [[ "${1:-}" == --upload ]]; then
    cat > "$out/Upload.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>upload</string>
<key>teamID</key><string>$APPLE_TEAM_ID</string>
<key>signingStyle</key><string>automatic</string>
<key>manageAppVersionAndBuildNumber</key><false/>
<key>uploadSymbols</key><true/>
</dict></plist>
EOF
    xcodebuild -exportArchive -archivePath "$archive" -exportPath "$out/export" \
        -exportOptionsPlist "$out/Upload.plist" -allowProvisioningUpdates
fi
