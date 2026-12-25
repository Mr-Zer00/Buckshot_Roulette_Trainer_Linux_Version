# CoreTune Linux Installer — Buckshot Roulette (Steam / Godot 4)

An unofficial helper script that installs the **CoreTune** trainer for
*Buckshot Roulette* (Steam version) on Linux, by applying the same PCK patch
that the official Windows installer performs.

## Credits

**CoreTune** — the trainer itself, its GDScript/C# code, and all in-game
features — was created by **malifedov**. All credit for the trainer belongs to
the author. Please support the original project.

- Project: https://github.com/Malifedov/CoreTune-BuckshotRoulette
- Nexus Mods: https://www.nexusmods.com/profile/Malifedov
- Boosty: https://boosty.to/malifedov

*Buckshot Roulette* is a game by **Mike Klubnika** and **CRITICAL REFLEX**;
all rights to the game belong to them.

This repository provides **only an unofficial Linux installer script**. It is
not affiliated with or endorsed by the parties above, and it does not
redistribute the trainer's files — they are downloaded from the official
repository at install time.

## Requirements

- A Linux system (tested on Debian 13 / KDE Plasma)
- The **Windows build** of Buckshot Roulette installed through Steam/Proton
  (the game folder must contain `Buckshot Roulette.exe`)
- `python3` and `git` (the script offers to install them if missing)

## Usage

```bash
chmod +x coretune.sh

# Install (auto-detects the game folder)
./coretune.sh

# Remove the mod and restore the original executable
./coretune.sh uninstall

# Specify the game folder manually
./coretune.sh --target "/path/to/Buckshot Roulette/Buckshot Roulette_windows"
```

## How it works

The script checks dependencies, downloads the CoreTune files, locates the game
(scanning known Steam libraries, including entries in `libraryfolders.vdf` and
Flatpak Steam), and patches the Godot PCK embedded in the executable. A `.bak`
backup is created on first run.

## Safety

If anything goes wrong, restore the backup with `./coretune.sh uninstall`, or
use **Steam → right-click the game → Properties → Installed Files → Verify
integrity of game files** to re-download the original executable.

## Disclaimer

Use at your own risk. Trainers provide an unfair advantage in multiplayer and
may lead to bans; this is intended for single-player use.
