#!/bin/bash
set -euo pipefail
r="$(cd "$(dirname "$0")/../Resources" && pwd)"
g="$r/game"
brew_prefix=/opt/homebrew
if [[ -x "$brew_prefix/bin/brew" ]]; then brew_prefix=$("$brew_prefix/bin/brew" --prefix); fi
mono="$brew_prefix/opt/mono/bin/mono"
data="$HOME/Library/Application Support/Shredders Revenge Unofficial Mac"
mkdir -p "$data/profile"
exec >>"$data/launcher.log" 2>&1
echo "Launch $(date)"
test -x "$mono"
export XDG_DATA_HOME="$data/profile"
export MONO_PATH="$g:$r/dlls:$r/monomod"
export DYLD_LIBRARY_PATH="$r/native:$brew_prefix/opt/sdl2-compat/lib:$brew_prefix/opt/faudio/lib"
export MONO_IOMAP=all FNA3D_FORCE_DRIVER=OpenGL FNA_SDL2_FORCE_BASE_PATH=0
cd "$g"
exec "$mono" "$r/MMLoader.exe" MONOMODDED_TMNT.exe "$@"
