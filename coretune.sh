#!/usr/bin/env bash
#==============================================================================
#  CoreTune Linux Installer — for Buckshot Roulette (Steam / Godot 4)
#==============================================================================
#  This is an UNOFFICIAL helper script that installs the CoreTune trainer on
#  Linux by applying the same PCK patch the official Windows installer performs.
#
#  CoreTune (the trainer itself) was created by Malifedov.
#  Original project: https://github.com/Malifedov/CoreTune-BuckshotRoulette
#  All credit for the trainer and its game-side code belongs to the author.
#
#  This script only ports the installation step to Linux. It is not affiliated
#  with or endorsed by the original author.
#
#  USAGE:
#    ./coretune.sh                      Install (auto-detects the game folder)
#    ./coretune.sh install              Same as above
#    ./coretune.sh uninstall            Restore the backup and remove the mod
#    ./coretune.sh --target "<path>"    Force the game folder explicitly
#    ./coretune.sh --help               Show this help
#
#  The "game folder" is the directory that contains "Buckshot Roulette.exe".
#
#  SAFETY NET: a ".bak" of the executable is created on first run. You can also
#  use Steam > right-click the game > Properties > Installed Files >
#  Verify integrity of game files to restore the original executable.
#==============================================================================
set -euo pipefail

REPO_URL="https://github.com/Malifedov/CoreTune-BuckshotRoulette.git"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/coretune-br"
REPO_DIR="$CACHE/repo"
ACTION="install"
TARGET=""
PM_INSTALL=""

# ---- small helpers -----------------------------------------------------------
c(){ printf '\033[%sm%s\033[0m\n' "$1" "$2"; }
info(){ c "1;34" "==> $1"; }
ok(){   c "1;32" "[OK] $1"; }
warn(){ c "1;33" "[!] $1"; }
die(){  c "1;31" "[ERROR] $1"; exit 1; }

prompt_yn(){  # $1 = question; returns 0 for yes, 1 otherwise
  local ans
  [ -t 0 ] || return 1
  printf '%s [Y/n] ' "$1"
  read -r ans
  case "${ans:-Y}" in [Yy]*) return 0 ;; *) return 1 ;; esac
}

# ---- argument parsing --------------------------------------------------------
while [ $# -gt 0 ]; do
  case "$1" in
    install|uninstall) ACTION="$1" ;;
    --target) shift; TARGET="${1:-}" ;;
    -h|--help) grep '^#' "$0" | sed 's/^#\s\{0,1\}//'; exit 0 ;;
    *) die "Unknown argument: $1" ;;
  esac
  shift
done

# ---- dependency management ---------------------------------------------------
detect_pm(){
  if   command -v apt-get >/dev/null 2>&1; then PM_INSTALL="apt-get install -y"
  elif command -v dnf     >/dev/null 2>&1; then PM_INSTALL="dnf install -y"
  elif command -v pacman  >/dev/null 2>&1; then PM_INSTALL="pacman -S --noconfirm"
  elif command -v zypper  >/dev/null 2>&1; then PM_INSTALL="zypper install -y"
  fi
}

map_pkg(){  # translate a command name into a package name for the detected PM
  case "$PM_INSTALL" in
    pacman*) case "$1" in python3) echo python ;; *) echo "$1" ;; esac ;;
    *) echo "$1" ;;
  esac
}

ensure_deps(){
  local missing=() dep pkgs=() cmd
  command -v python3 >/dev/null 2>&1 || missing+=("python3")
  if [ "$ACTION" = "install" ]; then
    command -v git >/dev/null 2>&1 || missing+=("git")
  fi
  if [ ${#missing[@]} -eq 0 ]; then
    ok "All required dependencies are present."
    return 0
  fi
  warn "Missing dependencies: ${missing[*]}"
  detect_pm
  if [ -z "$PM_INSTALL" ]; then
    die "No supported package manager detected. Please install manually: ${missing[*]}"
  fi
  for dep in "${missing[@]}"; do pkgs+=("$(map_pkg "$dep")"); done
  cmd="$PM_INSTALL ${pkgs[*]}"
  [ "$(id -u)" -ne 0 ] && cmd="sudo $cmd"
  echo "The following command would be run:"
  echo "    $cmd"
  if prompt_yn "Would you like to install the missing dependencies now?"; then
    eval "$cmd" || die "Dependency installation failed."
    for dep in "${missing[@]}"; do
      command -v "$dep" >/dev/null 2>&1 || die "Still missing after installation: $dep"
    done
    ok "Dependencies installed successfully."
  else
    die "Cannot continue without: ${missing[*]}"
  fi
}

# ---- game folder detection ---------------------------------------------------
vdf_libs(){
  local v
  for v in \
    "$HOME/.local/share/Steam/steamapps/libraryfolders.vdf" \
    "$HOME/.steam/steam/steamapps/libraryfolders.vdf" \
    "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/libraryfolders.vdf"; do
    [ -f "$v" ] && grep -oP '"path"\s*"\K[^"]+' "$v" 2>/dev/null || true
  done
}

detect_target(){
  local roots=() r f lib
  roots+=("$HOME/.local/share/Steam/steamapps/common")
  roots+=("$HOME/.steam/steam/steamapps/common")
  roots+=("$HOME/.steam/debian-installation/steamapps/common")
  roots+=("$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/common")
  while IFS= read -r lib; do
    [ -n "$lib" ] && roots+=("$lib/steamapps/common")
  done < <(vdf_libs || true)
  for r in "${roots[@]}"; do
    [ -d "$r" ] || continue
    f=$(find "$r" -maxdepth 3 -name "Buckshot Roulette.exe" 2>/dev/null | head -n1 || true)
    [ -n "$f" ] && { dirname "$f"; return 0; }
  done
  return 1
}

resolve_target(){
  # If a path was given but does not directly contain the exe, search within it.
  if [ -n "$TARGET" ] && [ ! -f "$TARGET/Buckshot Roulette.exe" ]; then
    local f
    f=$(find "$TARGET" -maxdepth 3 -name "Buckshot Roulette.exe" 2>/dev/null | head -n1 || true)
    [ -n "$f" ] && TARGET="$(dirname "$f")"
  fi
  if [ -z "$TARGET" ]; then
    info "Searching for the Buckshot Roulette installation..."
    TARGET="$(detect_target || true)"
  fi
  # Interactive fallback: ask the user to type the path.
  while [ -z "$TARGET" ] || [ ! -f "$TARGET/Buckshot Roulette.exe" ]; do
    if [ -n "$TARGET" ]; then
      local f
      f=$(find "$TARGET" -maxdepth 3 -name "Buckshot Roulette.exe" 2>/dev/null | head -n1 || true)
      if [ -n "$f" ]; then TARGET="$(dirname "$f")"; break; fi
      warn "'Buckshot Roulette.exe' was not found at: $TARGET"
    fi
    if [ ! -t 0 ]; then
      die "Game folder not found. Re-run with: --target \"/path/to/game/folder\""
    fi
    printf 'Enter the full path to the game folder (leave empty to cancel): '
    read -r TARGET
    [ -z "$TARGET" ] && die "Operation cancelled by the user."
    TARGET="${TARGET/#\~/$HOME}"   # expand a leading ~
  done
  ok "Game folder: $TARGET"
}

# ---- embedded Python patcher -------------------------------------------------
write_patcher(){
  PY="$(mktemp --suffix=.py)"
  trap 'rm -f "$PY"' EXIT
  cat > "$PY" <<'PYEOF'
#!/usr/bin/env python3
# PCK patcher (Godot 4, format v2). Reimplements the CoreTune install.ps1 logic.
import argparse, hashlib, os, shutil, sys
MAGIC = 0x43504447  # 'GDPC'
GLOBAL_PATH = "res://scripts/GlobalVariables.gd"
TARGETS_FULL = {
    "DealerIntelligence.gd": "res://scripts/DealerIntelligence.gd",
    "InteractionManager.gd": "res://scripts/InteractionManager.gd",
}
SEP = ("\n\n# " + "=" * 58 +
       "\n# CORETUNE MOD FOR GODOT 4 (STEAM)\n# " + "=" * 58 +
       "\n\n").encode("utf-8")
def u32(d, o): return int.from_bytes(d[o:o+4], "little")
def u64(d, o): return int.from_bytes(d[o:o+8], "little")
def find_pck(d):
    if len(d) >= 12 and u32(d, len(d)-4) == MAGIC:
        ds = u64(d, len(d)-12); cand = len(d)-12-ds
        if 0 <= cand < len(d) and u32(d, cand) == MAGIC: return cand
    if len(d) > 57826816+4 and u32(d, 57826816) == MAGIC: return 57826816
    return None
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--target", required=True)
    ap.add_argument("--assets", default=".")
    ap.add_argument("--uninstall", action="store_true")
    a = ap.parse_args()
    exe = os.path.join(a.target, "Buckshot Roulette.exe"); bak = exe + ".bak"
    if not os.path.isfile(exe): sys.exit(f"ERROR: not found: '{exe}'")
    if a.uninstall:
        if not os.path.isfile(bak): sys.exit("ERROR: no .bak backup to restore.")
        shutil.copy2(bak, exe); print("Backup restored. Mod removed."); return
    if os.path.isfile(bak):
        shutil.copy2(bak, exe); print("Starting from the clean original (.bak).")
    else:
        shutil.copy2(exe, bak); print("Backup created: Buckshot Roulette.exe.bak")
    d = bytearray(open(exe, "rb").read())
    pck = find_pck(d)
    if pck is None: sys.exit("ERROR: PCK (GDPC) not found inside the executable.")
    if u32(d, pck+4) != 2: print(f"WARNING: PCK format {u32(d, pck+4)} (expected 2).")
    file_base = u64(d, pck+24); count = u32(d, pck+96)
    print(f"PCK at {pck}, file_base={file_base}, {count} files.")
    entries, ptr = {}, pck + 100
    for _ in range(count):
        plen = u32(d, ptr)
        path = bytes(d[ptr+4:ptr+4+plen]).rstrip(b"\x00").decode("utf-8", "replace")
        ofs_pos = ptr + 4 + plen; entries[path] = ofs_pos
        ptr = ofs_pos + 8 + 8 + 16 + 4
    def inject(ofs_pos, nb):
        app = len(d) - 12; d[app:] = nb; p = len(d)
        d.extend((p - pck).to_bytes(8, "little") + MAGIC.to_bytes(4, "little"))
        d[ofs_pos:ofs_pos+8]     = (app - file_base).to_bytes(8, "little")
        d[ofs_pos+8:ofs_pos+16]  = len(nb).to_bytes(8, "little")
        d[ofs_pos+16:ofs_pos+32] = hashlib.md5(bytes(nb)).digest()
    def rd(n): return open(os.path.join(a.assets, n), "rb").read()
    if GLOBAL_PATH not in entries:
        print("Sample of .gd paths found inside the PCK:")
        for p in [x for x in entries if x.endswith('.gd')][:20]: print("   ", p)
        sys.exit(f"ERROR: required entry '{GLOBAL_PATH}' not found.")
    inject(entries[GLOBAL_PATH], rd("GlobalVariables.gd") + SEP + rd("coretune_mod.gd"))
    print("Injected: GlobalVariables.gd + coretune_mod.gd")
    for fn, path in TARGETS_FULL.items():
        fp = os.path.join(a.assets, fn)
        if os.path.isfile(fp) and path in entries:
            inject(entries[path], open(fp, "rb").read()); print(f"Injected: {fn}")
        else:
            print(f"Skipped (optional): {fn}")
    open(exe, "wb").write(d); print("Done. Patch applied successfully.")
if __name__ == "__main__":
    main()
PYEOF
}

# ---- main --------------------------------------------------------------------
ensure_deps
resolve_target
write_patcher

if [ "$ACTION" = "uninstall" ]; then
  info "Uninstalling CoreTune..."
  python3 -I "$PY" --uninstall --target "$TARGET"
  ok "Uninstall complete."
  exit 0
fi

mkdir -p "$CACHE"
if [ -d "$REPO_DIR/.git" ]; then
  info "Updating CoreTune files..."
  git -C "$REPO_DIR" pull --ff-only >/dev/null 2>&1 || warn "No update applied; using existing files."
else
  info "Downloading CoreTune..."
  git clone --depth 1 "$REPO_URL" "$REPO_DIR" >/dev/null 2>&1 || die "Failed to clone the repository."
fi

ASSETS="$REPO_DIR/steam_godot"
[ -f "$ASSETS/GlobalVariables.gd" ] && [ -f "$ASSETS/coretune_mod.gd" ] \
  || die "Required .gd files were not found in: $ASSETS"

info "Please close the game if it is running. Applying the patch..."
python3 -I "$PY" --assets "$ASSETS" --target "$TARGET"
ok "Installation complete. Launch Buckshot Roulette from Steam."
echo "To remove it later, run:  ./coretune.sh uninstall"
