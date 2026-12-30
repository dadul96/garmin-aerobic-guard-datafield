#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
test_root="$(mktemp -d)"
trap 'rm -rf -- "$test_root"' EXIT

test_home="$test_root/home"
test_state="$test_root/state"
test_sdk="$test_state/Sdks/connectiq-sdk-test"
real_config="$test_home/.Garmin/ConnectIQ/current-sdk.cfg"

mkdir -p \
    "$test_home/.Garmin/ConnectIQ" \
    "$test_sdk/bin" \
    "$test_state/Devices/edge840"

printf '%s\n' '/user/selected/connectiq-sdk' > "$real_config"

cp "$repo_dir/tools/testdata/fake_monkeyc.sh" "$test_sdk/bin/monkeyc"
chmod +x "$test_sdk/bin/monkeyc"

export TMPDIR="$test_root/tmp" GARMIN_DEVICE=edge840
mkdir "$TMPDIR"

assert_clean() {
    [[ -z "$(ls -A "$TMPDIR")" ]]
    [[ ! -e "$1/.local/share/garmin-codex" ]]
    [[ ! -e "$2/compiler-state" ]]
}

HOME="$test_home" GARMIN_STATE="$test_state" \
    "$repo_dir/tools/garmin" doctor >/dev/null
assert_clean "$test_home" "$test_sdk"

# Exercise the exit trap after the temporary SDK has been used.
if HOME="$test_home" GARMIN_STATE="$test_state" GARMIN_DEVICE=missing \
    "$repo_dir/tools/garmin" doctor >"$test_root/log" 2>&1; then
    echo "Expected missing device check to fail" >&2
    exit 1
fi
grep -q 'Device definition not found: missing' "$test_root/log"
assert_clean "$test_home" "$test_sdk"

expected="/user/selected/connectiq-sdk"
actual="$(cat "$real_config")"
[[ "$actual" == "$expected" ]] || {
    echo "tools/garmin changed the caller's current-sdk.cfg" >&2
    exit 1
}

standard_home="$test_root/standard-home"
standard_state="$standard_home/.Garmin/ConnectIQ"
standard_sdk="$standard_state/Sdks/connectiq-sdk-test"
standard_config="$standard_state/current-sdk.cfg"

mkdir -p \
    "$standard_sdk/bin" \
    "$standard_state/Devices/edge840"

printf '%s\n' '/user/selected/standard-sdk' > "$standard_config"
cp "$repo_dir/tools/testdata/fake_monkeyc.sh" "$standard_sdk/bin/monkeyc"
chmod +x "$standard_sdk/bin/monkeyc"

# Ignore a stale SDK cache link in the higher-priority state directory.
stale_sdks="$standard_home/xdg/garmin-connectiq/state/Sdks"
mkdir -p "$stale_sdks"
ln -s "$standard_home/deleted-cache" "$stale_sdks/old-sdk"

GARMIN_STATE="" HOME="$standard_home" XDG_DATA_HOME="$standard_home/xdg" \
    "$repo_dir/tools/garmin" doctor >/dev/null

assert_clean "$standard_home" "$standard_sdk"
expected="/user/selected/standard-sdk"
actual="$(cat "$standard_config")"
[[ "$actual" == "$expected" ]] || {
    echo "tools/garmin changed the standard Garmin current-sdk.cfg" >&2
    exit 1
}

echo "Garmin state isolation test passed."
