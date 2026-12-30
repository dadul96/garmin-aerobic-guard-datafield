#!/usr/bin/env bash
set -euo pipefail

[[ "$JAVA_TOOL_OPTIONS" == *"-Duser.home=\"$HOME\"" ]]
[[ -f "$HOME/.Garmin/ConnectIQ/current-sdk.cfg" ]]
[[ -d "$HOME/.Garmin/ConnectIQ/Devices" ]]

[[ ! -L "$HOME/.Garmin/ConnectIQ/Devices" ]]
sdk="$(cat "$HOME/.Garmin/ConnectIQ/current-sdk.cfg")"
[[ "$sdk" == "$HOME/.Garmin/ConnectIQ/Sdks/connectiq-sdk-test" ]]
[[ "$0" == "$sdk/bin/monkeyc" ]]
[[ ! -L "$sdk" ]]
touch "$sdk/compiler-state"

if [[ "${1:-}" == "--version" ]]; then
    echo "Fake Connect IQ compiler"
fi
