# Shredder’s Revenge Mac Launcher

Unofficial Apple Silicon compatibility launcher for the Steam release of
Teenage Mutant Ninja Turtles: Shredder’s Revenge. Build your own Mac app
locally using your Steam game and DLC files. This project distributes only
source and build scripts. Keep the generated app private because it contains
your game files.

The supported game build is **1.0.0.349**, from Steam app **1361510**, shared
depot **1361511**. The newer Linux-only depot **1361512** is a different
runtime and is unsupported. The builder checks the three managed input
assemblies before it does any patching.

## Import, Build, and Play

On an Apple Silicon Mac with macOS 14 or later, install the tools listed below and obtain your own Steam files. From this source checkout, run:

```sh
bash make-launcher.sh
open "Shredders Revenge Mac Launcher.app"
```

1. Under **Steam game files**, choose the folder containing `TMNT.exe`, `ParisEngine.dll`, and `Content`. The launcher checks that this is the supported Steam game build.
2. Under **Dimension Shellshock**, select the separate DLC depot if its assets are missing from your base files. **Radical Reptiles** data comes with the supported base files. Steam verifies ownership of both DLCs when you play.
3. Click **Build App…** and choose a new app path outside the input folders. The build runs in the background. **Open Build Log** shows details if it fails.
4. Keep Steam running and signed in, then click **Play**. The launcher remembers your input folders and the app it built.

Only the launcher source and build scripts are distributed. The launcher and playable app are built locally.

## Build on Apple Silicon

Install Steam, the Xcode Command Line Tools, and Homebrew. In Terminal:

```sh
brew install mono cmake ninja sdl2-compat faudio
```

Sign in to Steam with the account that owns the game. Use the Windows game
files from your Steam library, or open Steam’s Console through
[steam://nav/console](steam://nav/console) and enter:

```text
download_depot 1361510 1361511 5656605350306673283
```

Wait for Steam to print the completed download path. Use the directory that
contains `TMNT.exe`, `ParisEngine.dll`, and `Content`. For Dimension Shellshock,
Steam offers depot **2348930** to owners of that DLC:

```text
download_depot 1361510 2348930
```

Keep that completed depot separate from the base download and pass it as
the optional third argument. You can omit it if the base directory already
contains the installed Shellshock assets. Radical Reptiles character data
is bundled with the verified base files. It still requires its own Steam
license.

```sh
bash build.sh "/path/to/depot_1361511" "$HOME/Applications/Shredders Revenge.app" "/path/to/depot_2348930"
```

Create the output’s parent directory first. Open the resulting app while
Steam is running and signed in. The build is signed locally with an ad hoc
signature. The launcher log is in
`~/Library/Application Support/Shredders Revenge Unofficial Mac/launcher.log`.

## DLC and compatibility

**DLC warning:** Start Steam and sign in to the account that owns the DLC before launching the game. Otherwise, both Dimension Shellshock and Radical Reptiles will appear locked.

Steam’s own entitlement check runs at play time. The local compatibility
check can also recognize DLC that Steam confirms is owned when the required
content is present and the macOS client has no matching installed record.
The Mac build targets local play. Epic account linking and crossplay are
disabled because the Windows Steam files provide no macOS Epic runtime.
Other online features are outside the tested scope.

## Dependencies

The builder pins and fetches [FNAPatches and VisFree](https://github.com/JohnnyonFlame/FNAPatches),
[MonoMod](https://github.com/MonoMod/MonoMod), [FNAHacks](https://github.com/JohnnyonFlame/FNAHacks),
[FNA3D](https://github.com/FNA-XNA/FNA3D), [Theorafile](https://github.com/FNA-XNA/Theorafile),
and the [Steamworks.NET native dependency](https://github.com/rlabrecque/Steamworks.NET/tree/20.2.0).
Each dependency retains its upstream license. The game, assets, and
trademarks belong to their respective rights holders. This project is
unaffiliated with Steam, Tribute Games, Dotemu, and Nickelodeon.

## Verification

Built from an empty build workspace on an Apple M4 Pro running macOS 27.2.1,
using Mono 6.14.1, SDL2-compat 2.32.74, and FAudio 26.05. Verified the app
signature, Steam startup, Survival’s Mirage arena with both Mona Lisa and
Mondo Gecko, and normal quit without a new crash report. A separate
factory-fresh Mac and other OS or dependency versions remain untested.

The launcher source is MIT licensed. The license covers this repository's
original code and does not grant rights to the game or upstream dependencies.

## Credits

OpenAI Codex contributed Apple Silicon launcher and build tooling, Steam DLC compatibility, and local verification. The original game and upstream dependencies retain their respective credits.

## Support

[Support Robert McNiel’s porting work on Venmo](https://www.venmo.com/u/Rob808_2002).
