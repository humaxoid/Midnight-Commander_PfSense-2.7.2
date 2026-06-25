#!/bin/sh
#
# uninstall-mc.sh - completely remove Midnight Commander from pfSense 2.7.2
#                   without leaving install traces.
#
# Removes: the mc package, its orphaned dependencies (pkg autoremove),
#          the localization wrapper /usr/local/bin/mcru, the user's mc
#          configs (~/.config/mc, ~/.local/share/mc, ~/.cache/mc), and the
#          temporary FreeBSD repository if it is still present.
#
# Run with:          sh uninstall-mc.sh
# Preview only:      sh uninstall-mc.sh -n      (removes nothing, just shows)
#
set -u

WRAPPER="/usr/local/bin/mcru"
REPO_FILE="/usr/local/etc/pkg/repos/FreeBSD_tmp.conf"

DRY=0
case "${1:-}" in
    -n|--dry-run) DRY=1 ;;
    "" ) ;;
    * ) printf 'Unknown option: %s\nUsage: %s [-n|--dry-run]\n' "$1" "$0" >&2; exit 2 ;;
esac

# ---------------------------------------------------------------- colors ----
if [ -t 1 ]; then
    ESC=$(printf '\033')
    C_RESET="${ESC}[0m";    C_RED="${ESC}[1;31m";  C_GREEN="${ESC}[1;32m"
    C_YELLOW="${ESC}[1;33m"; C_BLUE="${ESC}[1;34m"; C_CYAN="${ESC}[1;36m"
    C_BOLD="${ESC}[1m"
else
    C_RESET=; C_RED=; C_GREEN=; C_YELLOW=; C_BLUE=; C_CYAN=; C_BOLD=
fi
info() { printf '%s[INFO]%s %s\n' "$C_CYAN"   "$C_RESET" "$*"; }
ok()   { printf '%s[ OK ]%s %s\n' "$C_GREEN"  "$C_RESET" "$*"; }
warn() { printf '%s[WARN]%s %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
err()  { printf '%s[FAIL]%s %s\n' "$C_RED"    "$C_RESET" "$*" >&2; }
step() { printf '\n%s==>%s %s%s%s\n'  "$C_BLUE" "$C_RESET" "$C_BOLD" "$*" "$C_RESET"; }

# rm honouring dry-run mode
do_rm() {
    if [ "$DRY" -eq 1 ]; then
        info "(preview) rm -rf $1"
    else
        rm -rf "$1" && ok "Removed: $1"
    fi
}

# -------------------------------------------------------------- checks ------
if [ "$(id -u)" -ne 0 ]; then
    err "Please run this script as root."
    exit 1
fi

if [ "$DRY" -eq 1 ]; then
    printf '%sPreview of mc removal (nothing will be removed)%s\n' "$C_BOLD" "$C_RESET"
else
    printf '%sRemoving Midnight Commander and install traces%s\n' "$C_BOLD" "$C_RESET"
fi

# -------------------------------------------------------- 1. package mc -----
step "Step 1/4  Removing the mc package"
if pkg info -e mc 2>/dev/null; then
    if [ "$DRY" -eq 1 ]; then
        info "(preview) pkg delete -y mc"
    else
        if pkg delete -y mc; then ok "Package mc removed"; else err "Failed to remove mc"; fi
    fi
else
    info "Package mc is not installed - skipping."
fi

# -------------------------------------------------------- 2. dependencies ---
step "Step 2/4  Removing orphaned dependencies (autoremove)"
if [ "$DRY" -eq 1 ]; then
    pkg autoremove -n
else
    pkg autoremove -y && ok "Dependencies removed"
fi

# -------------------------------------------------------- 3. wrapper --------
step "Step 3/4  Removing the localization wrapper"
if [ -f "$WRAPPER" ]; then
    do_rm "$WRAPPER"
else
    info "Wrapper $WRAPPER not present - skipping."
fi

# -------------------------------------------------------- 4. traces ---------
step "Step 4/4  Cleaning user configs and temporary files"
HOMEDIR="${HOME:-/root}"
for d in "$HOMEDIR/.config/mc" "$HOMEDIR/.local/share/mc" "$HOMEDIR/.cache/mc"; do
    [ -e "$d" ] && do_rm "$d"
done
[ -e "$REPO_FILE" ] && do_rm "$REPO_FILE"

# -------------------------------------------------------- summary -----------
printf '\n'
if [ "$DRY" -eq 1 ]; then
    info "This was a preview. Run without -n to actually remove."
else
    ok "mc and install traces removed."
    info "In the root console (tcsh) run ${C_BOLD}rehash${C_RESET} to forget the path to mc."
fi
