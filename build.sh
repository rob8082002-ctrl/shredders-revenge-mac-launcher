#!/bin/bash
set -euo pipefail

validate_only=false
if [[ "${1:-}" == --validate ]]; then
    validate_only=true
    shift
    if [[ $# != 1 && $# != 2 ]]; then
        echo "Usage: $0 --validate STEAM_BASE_DIRECTORY [SHELLSHOCK_DEPOT_DIRECTORY]" >&2
        exit 64
    fi
    dlc_input="${2:-}"
else
    if [[ $# != 2 && $# != 3 ]]; then
        echo "Usage: $0 STEAM_BASE_DIRECTORY NEW_OUTPUT.app [SHELLSHOCK_DEPOT_DIRECTORY]" >&2
        exit 64
    fi
    dlc_input="${3:-}"
fi
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || { echo "Apple Silicon macOS required." >&2; exit 69; }
root=$(cd "$(dirname "$0")" && pwd)
base=$(cd "$1" && pwd -P)
shellshock_asset=Content/2d/Animations/BG/Survival/Aftermath/Aftermath.zpbn
dlc=""
if [[ -n "$dlc_input" ]]; then
    dlc=$(cd "$dlc_input" && pwd -P)
    [[ -s "$dlc/$shellshock_asset" ]] || { echo "Dimension Shellshock depot is missing its Aftermath asset." >&2; exit 65; }
fi

verify() {
    local actual
    actual=$(shasum -a 256 "$2")
    [[ "${actual%% *}" == "$1" ]] || { echo "Unsupported checksum: $2" >&2; exit 65; }
}
verify 36435cc7e1063f76e4641c92f95601414b62c1faeda39a64ccc270eef6d82cc6 "$base/TMNT.exe"
verify 02fae3072962c2304f9f086db1680d8111d24cbf2f16a362c262809c62e4e7de "$base/ParisEngine.dll"
verify 5e1a85925bcac803f81377a6866c623c7c3c8744af283bd5711fb3f2b02fd623 "$base/Steamworks.NET.dll"
[[ -s "$base/Content/Videos/TMNT_GameIntro.ogv" ]] || { echo "The base depot is missing the game intro." >&2; exit 65; }

if $validate_only; then
    echo "Supported Steam game files validated."
    if [[ -n "$dlc" || -s "$base/$shellshock_asset" ]]; then
        echo "Dimension Shellshock content found."
    else
        echo "Dimension Shellshock content is absent. Import its depot to include it."
    fi
    echo "Radical Reptiles content comes with the supported base files. Steam checks ownership at play time."
    exit 0
fi

case "$2" in *.app) ;; *) echo "Output path must end in .app." >&2; exit 64;; esac
output_dir=$(cd "$(dirname "$2")" && pwd -P)
output="$output_dir/$(basename "$2")"
for input in "$base" "$dlc"; do
    [[ -n "$input" ]] || continue
    case "$output_dir/" in
        "$input/"*) echo "Choose an output folder outside the imported game and DLC folders." >&2; exit 64;;
    esac
done
[[ ! -e "$output" && ! -L "$output" ]] || { echo "Output already exists: $output" >&2; exit 73; }

for tool in brew git curl cmake ninja codesign ditto rsync; do command -v "$tool" >/dev/null; done
for dep in mono sdl2-compat faudio; do brew list --versions "$dep" >/dev/null; done
brew_prefix=$(brew --prefix)
mono_prefix=$(brew --prefix mono)
mono_lib="$mono_prefix/lib/mono/4.5"
export PATH="$mono_prefix/bin:$PATH"

work=$(mktemp -d "${TMPDIR:-/tmp}/shredders-revenge-build.XXXXXX")
stage=$(mktemp -d "$(dirname "$output")/.shredders-stage.XXXXXX")
trap 'rm -rf -- "$work" "$stage"' EXIT

fetch() {
    curl --proto '=https' --tlsv1.2 --fail --silent --show-error --location --max-time 300 "$1" -o "$2"
    verify "$3" "$2"
}
checkout() {
    git init -q "$work/$3"
    git -C "$work/$3" fetch -q --depth=1 "$1" "$2"
    git -C "$work/$3" checkout -q --detach FETCH_HEAD
    [[ "$(git -C "$work/$3" rev-parse HEAD)" == "$2" ]]
    git -C "$work/$3" submodule update --init --recursive --depth 1
}

checkout https://github.com/JohnnyonFlame/FNAPatches.git 0c998adb4ce3f0dd5a0407a85a236a27450a4bee upstream
checkout https://github.com/FNA-XNA/FNA3D.git e625e845edf6ed4939601b0eba4c93e20ab3026f FNA3D
checkout https://github.com/FNA-XNA/Theorafile.git 70fef0f8f38727da61039a23c7003f481f583e1c Theorafile
fetch https://github.com/MonoMod/MonoMod/releases/download/v22.05.01.01/MonoMod-22.05.01.01-net452.zip "$work/monomod.zip" d4309f6ccccc428fec74ee929490b01a1b19c900ca7e7ceeaf55bd4466f529dc
fetch https://github.com/JohnnyonFlame/FNAHacks/releases/download/IntPtr-SoundEffect/FNA_3d954a5-aarch64.tar.gz "$work/fna.tar.gz" 9da2b2803812a91dff931d63ccf33531ca25d654d94feb11a45fa82007744cca

app="$stage/$(basename "$output")"
r="$app/Contents/Resources"
g="$r/game"
mm="$r/monomod"
mkdir -p "$app/Contents/MacOS" "$r/native" "$mm"
ditto "$base" "$g"
if [[ -n "$dlc" ]]; then rsync -a --ignore-existing "$dlc/Content/" "$g/Content/"; fi
unzip -oq "$work/monomod.zip" -d "$mm"
tar -xzf "$work/fna.tar.gz" -C "$work" dlls
ditto "$work/dlls" "$r/dlls"
cp "$r/dlls/FNA.dll" "$r/dlls/FNA.dll.config" "$g/"

make -C "$work/upstream/VisFree" MONO_PREFIX="$mono_prefix"
mcs -optimize "$work/upstream/MMLoader.cs" -out:"$r/MMLoader.exe"
mkdir "$work/patches"
for mod in ParisEngine TMNT; do
    MONO_PATH="$mono_lib" mono "$work/upstream/VisFree/bin/Release/VisFree.exe" \
        "$work/patches/$mod.TMNTSRPatches.mm.dll" "$work/upstream/TMNTSR/$mod.TMNTSRPatches.mm.cs" -- \
        "$g/ParisEngine.dll" "$g/TMNT.exe" "$r/dlls/FNA.dll" "$r/dlls/SDL2-CS.dll" "$mm/MonoMod.exe" \
        "$mono_lib/Facades/netstandard.dll" "$mono_lib"/*.dll
done
(
    cd "$g"
    export MONOMOD_MODS="$work/patches" MONOMOD_DEPDIRS="$g:$mm" MONO_PATH="$g:$mm"
    mono "$mm/MonoMod.exe" ParisEngine.dll
    mono "$mm/MonoMod.exe" TMNT.exe
)
bash "$root/patch-runtime.sh" "$g" "$mm" "$work/fixed"
cp "$work/fixed/MONOMODDED_TMNT.exe" "$g/"
mcs -r:"$mm/Mono.Cecil.dll" -out:"$work/SkipEpicCrossplay.exe" "$root/SkipEpicCrossplay.cs"
MONO_PATH="$mm" mono "$work/SkipEpicCrossplay.exe" "$work/fixed/MONOMODDED_ParisEngine.dll" "$g/MONOMODDED_ParisEngine.dll"

cmake -S "$work/FNA3D" -B "$work/fna3d-build" -G Ninja -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DCMAKE_BUILD_TYPE=Release -DSDL2_INCLUDE_DIRS="$brew_prefix/opt/sdl2-compat/include/SDL2" \
    -DSDL2_LIBRARIES="$brew_prefix/opt/sdl2-compat/lib/libSDL2.dylib"
cmake --build "$work/fna3d-build" --parallel 6
make -C "$work/Theorafile" -j 6
cp -L "$work/fna3d-build/libFNA3D.0.dylib" "$work/Theorafile/libtheorafile.dylib" "$r/native/"
fetch https://raw.githubusercontent.com/rlabrecque/Steamworks.NET/20.2.0/com.rlabrecque.steamworks.net/Plugins/steam_api.bundle/Contents/MacOS/libsteam_api.dylib "$r/native/libsteam_api.dylib" 4d47f19bdea2e7aba06a052570855903376ae47accca439ae9fb184528846d85
printf '<configuration><dllmap dll="steam_api64" os="osx" target="libsteam_api.dylib"/></configuration>\n' > "$g/Steamworks.NET.dll.config"
printf '1361510\n' > "$g/steam_appid.txt"
ln -sf TMNT_GameIntro.ogv "$g/Content/Videos/PATCH_TMNT_GameIntro.ogv"

cp "$root/run-clean.sh" "$app/Contents/MacOS/launcher"
cp "$root/Info.plist" "$app/Contents/Info.plist"
chmod +x "$app/Contents/MacOS/launcher"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
mv -n "$app" "$output"
[[ ! -e "$app" ]] || { echo "Output appeared during build: $output" >&2; exit 73; }
echo "$output"
