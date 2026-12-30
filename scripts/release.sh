#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
out=${LITEBOX_RELEASE_DIR:-$root/build/release}
profile=${LITEBOX_NOTARY_PROFILE:-litebox-notary}
archive=$out/Litebox.xcarchive
app=$out/Litebox.app
upload=$out/notarize.zip

fail() {
  printf 'What happened: %s\nWhy: %s\nNext step: %s\n' "$1" "$2" "$3" >&2
  exit 1
}

identity=${LITEBOX_SIGNING_IDENTITY:-$(security find-identity -v -p codesigning |
  sed -n 's/.*"\(Developer ID Application: .*\)"$/\1/p' | sort -u)}
[ -n "$identity" ] || fail "No signing identity was found." \
  "The keychain has no Developer ID Application certificate." \
  "Add the certificate in Xcode, or set LITEBOX_SIGNING_IDENTITY."
[ "$(printf '%s\n' "$identity" | wc -l)" -eq 1 ] || fail "More than one signing identity was found." \
  "The script will not guess which one to use." "Set LITEBOX_SIGNING_IDENTITY to one of them."
xcrun notarytool history --keychain-profile "$profile" >/dev/null 2>&1 ||
  fail "The notary credentials do not work." \
    "The keychain profile '$profile' is missing or was refused, or Apple could not be reached." \
    "Run 'xcrun notarytool store-credentials $profile', or set LITEBOX_NOTARY_PROFILE."

sign() {
  codesign --force --options runtime --timestamp --sign "$identity" "$1"
}

cli() {
  swift build --package-path "$root/LiteboxKit" -c release --arch arm64 "$@"
}

mkdir -p "$out"
rm -rf "$archive" "$app" "$upload"
cli --product litebox || fail "The command line tool did not build." \
  "Swift reported the error above. The package must have a product named litebox." \
  "Fix the error, then run this script again."
tool=$(cli --show-bin-path)/litebox
xcodebuild archive -quiet -project "$root/Litebox.xcodeproj" -scheme Litebox \
  -destination 'generic/platform=macOS' -derivedDataPath "$out/derived" -archivePath "$archive" ||
  fail "The app did not archive." "Xcode reported the error above." "Fix it, then run this script again."

ditto "$archive/Products/Applications/Litebox.app" "$app"
mkdir -p "$app/Contents/Helpers"
cp "$tool" "$app/Contents/Helpers/litebox"
sign "$app/Contents/Helpers/litebox"
sign "$app"
codesign --verify --deep --strict "$app"

ditto -c -k --keepParent "$app" "$upload"
xcrun notarytool submit "$upload" --keychain-profile "$profile" --wait --output-format json \
  >"$out/notary.json" || fail "Notarizing did not finish." \
  "notarytool reported the error above." "Check the network and the credentials, then run again."
[ "$(plutil -extract status raw -o - "$out/notary.json")" = Accepted ] || fail "Apple refused the app." \
  "The answer is in $out/notary.json." \
  "Run 'xcrun notarytool log <id> --keychain-profile $profile' with the id from that file."
xcrun stapler staple "$app"
spctl --assess --type execute "$app"

version=$(plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist")
zip=$out/Litebox-$version.zip
rm -f "$zip" "$upload"
ditto -c -k --keepParent "$app" "$zip"
checksum=$(shasum -a 256 "$zip" | cut -d ' ' -f 1)
sed -e "s/__VERSION__/$version/" -e "s/__SHA256__/$checksum/" "$root/scripts/litebox.rb.template" \
  >"$out/litebox.rb"
printf 'Ready, nothing was published:\n  %s\n  %s\n' "$zip" "$out/litebox.rb"
