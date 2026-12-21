#!/bin/zsh
# Builds SimpleCommander as a universal (Apple silicon + Intel) app, signed with a Developer ID certificate, wraps it
# into a .dmg, notarizes it with Apple and staples the ticket, so it opens without Gatekeeper warnings on any Mac.
#
# One-time setup: store notary credentials in the keychain under the profile name "SimpleCommander", using an
# app-specific password from https://account.apple.com (Sign-In and Security > App-Specific Passwords):
#   xcrun notarytool store-credentials SimpleCommander --apple-id <your Apple ID> --team-id <your team ID>
#
# Usage: Scripts/build_simplecommander_release.sh [--skip-notarization]
# Result: build/release/SimpleCommander-<version>(<build>).dmg

set -e
set -o pipefail

NOTARY_PROFILE="${NOTARY_PROFILE:-SimpleCommander}"
SIGN_IDENTITY="${SIGN_IDENTITY:-Developer ID Application: Tom Lorenz (K6QN2C7Q55)}"

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="${ROOT_DIR}/build/release"
DERIVED="${ROOT_DIR}/build/DerivedData"
APP="${DERIVED}/Build/Products/Release_NonMAS_Trial/SimpleCommander.app"
mkdir -p "${OUT_DIR}"

# --timestamp: notarization requires a secure timestamp from Apple on every signature.
# CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO: keeps Xcode from adding the get-task-allow (debugging) entitlement,
# which notarization rejects.
echo "==> Building"
xcodebuild -project "${ROOT_DIR}/Source/NimbleCommander/NimbleCommander.xcodeproj" \
    -scheme NimbleCommander-NonMAS -configuration Release -derivedDataPath "${DERIVED}" \
    ONLY_ACTIVE_ARCH=NO OTHER_CODE_SIGN_FLAGS="--timestamp" CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
    build >| "${OUT_DIR}/xcodebuild.log" 2>&1 || { tail -30 "${OUT_DIR}/xcodebuild.log"; exit 1; }

# Sparkle ships its helper programs only ad-hoc signed, which notarization rejects. Re-sign them inside-out with the
# Developer ID, as Sparkle's documentation describes, then re-seal the framework and the app around them.
echo "==> Re-signing Sparkle's components"
SIGN=(codesign --force --sign "${SIGN_IDENTITY}" --options runtime --timestamp)
SPARKLE="${APP}/Contents/Frameworks/Sparkle.framework"
"${SIGN[@]}" "${SPARKLE}/Versions/B/XPCServices/Installer.xpc"
"${SIGN[@]}" --preserve-metadata=entitlements "${SPARKLE}/Versions/B/XPCServices/Downloader.xpc"
"${SIGN[@]}" "${SPARKLE}/Versions/B/Autoupdate"
"${SIGN[@]}" "${SPARKLE}/Versions/B/Updater.app"
"${SIGN[@]}" "${SPARKLE}"

# The privileged helper and the XPC services come from sub-projects whose signatures the build may reuse, still with
# the get-task-allow (debugging) entitlement. Re-sign them with the same entitlements minus that one.
echo "==> Removing get-task-allow from nested code"
for NESTED in "${APP}/Contents/Library/LaunchServices/"* "${APP}/Contents/XPCServices/"*.xpc; do
    ENT_FILE="${OUT_DIR}/nested.entitlements"
    codesign -d --entitlements - --xml "${NESTED}" >| "${ENT_FILE}" 2>/dev/null || true
    [[ -s "${ENT_FILE}" ]] || printf '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict/></plist>\n' >| "${ENT_FILE}"
    /usr/libexec/PlistBuddy -c "Delete :com.apple.security.get-task-allow" "${ENT_FILE}" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Delete :com.apple.application-identifier" "${ENT_FILE}" 2>/dev/null || true
    "${SIGN[@]}" --preserve-metadata=identifier,requirements --entitlements "${ENT_FILE}" "${NESTED}"
    rm -f "${ENT_FILE}"
done

"${SIGN[@]}" --preserve-metadata=entitlements,requirements "${APP}"

echo "==> Checking signatures"
codesign --verify --deep --strict "${APP}"
# (Outputs are captured first: with pipefail, "grep -q" closing the pipe early would count as a failure.)
ENTITLEMENTS=$(codesign -d --entitlements - --xml "${APP}" 2>/dev/null)
if [[ "${ENTITLEMENTS}" == *get-task-allow* ]]; then
    echo "error: the app still has the get-task-allow entitlement" >&2
    exit 1
fi
find "${APP}/Contents" -type f -perm +111 -not -path "*/Resources/*" | while read -r BINARY; do
    SIGNATURE=$(codesign -dvv "${BINARY}" 2>&1)
    if [[ "${SIGNATURE}" != *$'\nTimestamp='* ]]; then
        echo "error: no secure timestamp on ${BINARY#${APP}/}" >&2
        exit 1
    fi
    ENTITLEMENTS=$(codesign -d --entitlements - --xml "${BINARY}" 2>/dev/null)
    if [[ "${ENTITLEMENTS}" == *get-task-allow* ]]; then
        echo "error: ${BINARY#${APP}/} has the get-task-allow entitlement" >&2
        exit 1
    fi
done

VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "${APP}/Contents/Info.plist")
BUILD=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "${APP}/Contents/Info.plist")
DMG="${OUT_DIR}/SimpleCommander-${VERSION}(${BUILD}).dmg"

echo "==> Creating ${DMG:t}"
STAGING="${OUT_DIR}/dmg-staging"
rm -rf "${STAGING}" "${DMG}"
mkdir -p "${STAGING}"
ditto "${APP}" "${STAGING}/SimpleCommander.app"
ln -s /Applications "${STAGING}/Applications"
hdiutil create -quiet -volname "SimpleCommander" -srcfolder "${STAGING}" -fs HFS+ -format UDZO "${DMG}"
rm -rf "${STAGING}"
codesign --sign "${SIGN_IDENTITY}" --timestamp "${DMG}"

if [[ "$1" == "--skip-notarization" ]]; then
    echo "==> Skipped notarization: ${DMG}"
    exit 0
fi

echo "==> Notarizing (usually takes a few minutes)"
xcrun notarytool submit "${DMG}" --keychain-profile "${NOTARY_PROFILE}" --wait | tee "${OUT_DIR}/notarytool.log"
if ! grep -q "status: Accepted" "${OUT_DIR}/notarytool.log"; then
    ID=$(grep -m1 "  id:" "${OUT_DIR}/notarytool.log" | awk '{print $2}')
    [[ -n "${ID}" ]] && xcrun notarytool log "${ID}" --keychain-profile "${NOTARY_PROFILE}"
    exit 1
fi

echo "==> Stapling"
xcrun stapler staple "${DMG}"
spctl --assess --type open --context context:primary-signature --verbose "${DMG}"
echo "==> Done: ${DMG}"
