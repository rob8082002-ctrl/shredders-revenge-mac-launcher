#!/bin/bash
set -euo pipefail
if [[ $# != 3 ]]; then
    echo "Usage: $0 INPUT_GAME_DIRECTORY MONOMOD_DIRECTORY NEW_OUTPUT_DIRECTORY" >&2
    exit 64
fi
root=$(cd "$(dirname "$0")" && pwd)
game=$(cd "$1" && pwd)
monomod=$(cd "$2" && pwd)
output="$3"
for file in "$game/MONOMODDED_TMNT.exe" "$game/MONOMODDED_ParisEngine.dll" "$game/Steamworks.NET.dll" "$monomod/Mono.Cecil.dll"; do
    [[ -f "$file" ]] || { echo "Missing required input: $file" >&2; exit 66; }
done
for tool in mcs mono; do
    command -v "$tool" >/dev/null || { echo "Install Mono development tools ($tool missing)." >&2; exit 69; }
done
work=$(mktemp -d "${TMPDIR:-/tmp}/shredders-runtime.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
export MONO_PATH="$monomod"
for tool in RestoreSteamDlc SupportBundledDlc FixShutdown; do
    mcs -r:"$monomod/Mono.Cecil.dll" -out:"$work/$tool.exe" "$root/$tool.cs"
done
mono "$work/RestoreSteamDlc.exe" "$game/MONOMODDED_ParisEngine.dll" "$work/ParisEngine-Steam.dll"
mono "$work/SupportBundledDlc.exe" "$work/ParisEngine-Steam.dll" "$game/Steamworks.NET.dll" "$work/MONOMODDED_ParisEngine.dll"
mono "$work/FixShutdown.exe" "$game/MONOMODDED_TMNT.exe" "$work/MONOMODDED_TMNT.exe"
mkdir "$output"
cp "$work/MONOMODDED_TMNT.exe" "$work/MONOMODDED_ParisEngine.dll" "$output/"
