#!/bin/sh
#
# install-mc.sh - install GNU Midnight Commander (mc) on pfSense 2.7.2
#
# Installs mc from the FreeBSD 14 repository (quarterly) by temporarily
# enabling it, then disables it again right away. If pkg upgrades itself to
# the FreeBSD version during the install (which breaks the pfSense package
# manager), the script automatically rolls pkg back to the stock pfSense
# version.
#
# Run with:  sh install-mc.sh
#
set -u

REPO_FILE="/usr/local/etc/pkg/repos/FreeBSD_tmp.conf"
FREEBSD_URL="pkg+http://pkg.FreeBSD.org/FreeBSD:14:amd64/quarterly"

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

cleanup() { rm -f "$REPO_FILE"; }
trap cleanup EXIT INT TERM

# -------------------------------------------------------------- checks ------
if [ "$(id -u)" -ne 0 ]; then
    err "Please run this script as root."
    exit 1
fi

printf '%s' "$C_BOLD"
printf 'Installing GNU Midnight Commander on pfSense 2.7.2\n'
printf '%s' "$C_RESET"

if pkg info -e mc 2>/dev/null; then
    ok "mc is already installed: $(mc --version 2>/dev/null | head -1)"
    info "Nothing to do. Use uninstall-mc.sh to remove it."
    exit 0
fi

ORIG_PKG=$(pkg -v 2>/dev/null)
info "Current pkg version: ${ORIG_PKG:-unknown}"

# -------------------------------------------------------- 1. repository -----
step "Step 1/5  Enabling temporary FreeBSD 14 repository (quarterly)"
mkdir -p "$(dirname "$REPO_FILE")"
printf 'FreeBSD_tmp: {\n  url: "%s",\n  mirror_type: "srv",\n  enabled: yes\n}\n' \
    "$FREEBSD_URL" > "$REPO_FILE"
ok "Repository written: $REPO_FILE"

# -------------------------------------------------------- 2. update ---------
step "Step 2/5  Updating the package catalogue"
if ! env IGNORE_OSVERSION=yes ASSUME_ALWAYS_YES=yes pkg update; then
    err "Failed to update the package catalogue. Check internet/DNS."
    exit 1
fi
ok "Catalogue updated"

# -------------------------------------------------------- 3. install --------
step "Step 3/5  Installing mc and its dependencies"
if ! env IGNORE_OSVERSION=yes ASSUME_ALWAYS_YES=yes pkg install mc; then
    err "mc installation failed."
    exit 1
fi
ok "Package mc installed"

# -------------------------------------------------------- 4. disable repo ---
step "Step 4/5  Disabling the temporary FreeBSD repository"
cleanup
trap - EXIT INT TERM
ok "FreeBSD repository removed"

# pkg may have upgraded itself to the FreeBSD version - roll it back to pfSense
NEW_PKG=$(pkg -v 2>/dev/null)
if [ -n "$ORIG_PKG" ] && [ "$NEW_PKG" != "$ORIG_PKG" ]; then
    warn "pkg upgraded itself ($ORIG_PKG -> $NEW_PKG) - this breaks the pfSense package manager."
    info "Rolling pkg back to the stock pfSense version..."
    if env IGNORE_OSVERSION=yes ASSUME_ALWAYS_YES=yes pkg-static install -f pkg; then
        rm -f /usr/local/etc/pkg.conf
        ok "pkg restored to version $(pkg -v)"
    else
        err "Failed to roll pkg back! Do it manually: pkg-static install -f pkg"
    fi
else
    info "pkg unchanged ($NEW_PKG) - no rollback needed."
fi

# -------------------------------------------------------- 5. verify ---------
step "Step 5/5  Final check"
pkg update >/dev/null 2>&1
if pkg info -e mc 2>/dev/null; then
    ok "Done: $(mc --version | head -1)"
    printf '\n'
    info "In the root console (tcsh) run ${C_BOLD}rehash${C_RESET} so the mc command becomes visible,"
    info "or launch it by full path: /usr/local/bin/mc"
    info "For a Russian interface: run mc-russian.sh"
    warn "NEVER run 'pkg upgrade' - it will again replace pkg and system libraries."
    warn "After a pfSense firmware upgrade mc will be gone - reinstall with this script."
else
    err "mc not found after installation."
    exit 1
fi
