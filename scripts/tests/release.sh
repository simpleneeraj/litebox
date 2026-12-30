#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"

stub() {
  { echo '#!/bin/sh'; cat; } >"$work/bin/$1"
  chmod +x "$work/bin/$1"
}

stub security <<'STUB'
[ -z "${NO_IDENTITY:-}" ] && echo '  1) AB "Developer ID Application: Example (TEAM)"'
[ -n "${TWO_IDENTITIES:-}" ] && echo '  2) CD "Developer ID Application: Other (TEAM)"'
exit 0
STUB
stub xcrun <<'STUB'
case "$1 $2" in
  "notarytool history") [ -z "${NO_PROFILE:-}" ] ;;
  "notarytool submit") echo "{\"status\": \"${STATUS:-Accepted}\"}" ;;
esac
STUB
stub swift <<'STUB'
[ -n "${NO_CLI:-}" ] && exit 1
case "$*" in *--show-bin-path*) echo "$WORK" ;; esac
STUB
stub xcodebuild <<'STUB'
while [ "$1" != -archivePath ]; do shift; done
contents=$2/Products/Applications/Litebox.app/Contents
mkdir -p "$contents"
echo '{"CFBundleShortVersionString": "9.9"}' >"$contents/Info.plist"
STUB
stub ditto <<'STUB'
if [ "$1" = -c ]; then
  for last; do :; done
  echo zip >"$last"
else
  cp -R "$1" "$2"
fi
STUB
stub codesign </dev/null
stub spctl </dev/null
touch "$work/litebox"

release() {
  env PATH="$work/bin:$PATH" WORK="$work" LITEBOX_RELEASE_DIR="$work/out" \
    LITEBOX_SIGNING_IDENTITY= "$@" sh "$root/scripts/release.sh" 2>&1
}

expect_failure() {
  message=$1
  shift
  if output=$(release "$@") || ! printf '%s' "$output" | grep -q "$message"; then
    printf 'Release test failed: expected "%s", got:\n%s\n' "$message" "$output" >&2
    exit 1
  fi
}

expect_failure "No signing identity" NO_IDENTITY=1
expect_failure "More than one signing identity" TWO_IDENTITIES=1
expect_failure "notary credentials do not work" NO_PROFILE=1
expect_failure "command line tool did not build" NO_CLI=1
expect_failure "Apple refused the app" STATUS=Invalid

release >/dev/null
test -f "$work/out/Litebox-9.9.zip"
test -f "$work/out/Litebox.app/Contents/Helpers/litebox"
grep -q 'version "9.9"' "$work/out/litebox.rb"
[ "$(grep -c __ "$work/out/litebox.rb")" = 0 ]
ruby -c "$work/out/litebox.rb" >/dev/null
echo "The release script is fine."
