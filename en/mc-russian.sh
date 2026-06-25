#!/bin/sh
#
# mc-russian.sh - Russian localization of Midnight Commander on pfSense 2.7.2
#
# Creates a wrapper /usr/local/bin/mcru that launches mc with the Russian
# locale ru_RU.UTF-8 (Russian menu + correct Cyrillic input/display).
# The mc package itself is not touched; the change is easy to undo
# (uninstall-mc.sh).
#
# Run with:  sh mc-russian.sh
#
set -u

WRAPPER="/usr/local/bin/mcru"
MO="/usr/local/share/locale/ru/LC_MESSAGES/mc.mo"
LOCALE="ru_RU.UTF-8"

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

# -------------------------------------------------------------- checks ------
if [ "$(id -u)" -ne 0 ]; then
    err "Please run this script as root."
    exit 1
fi

if ! pkg info -e mc 2>/dev/null; then
    err "mc is not installed. Run install-mc.sh first."
    exit 1
fi

printf '%sRussian localization of Midnight Commander%s\n' "$C_BOLD" "$C_RESET"

# -------------------------------------------------------- 1. locale ---------
step "Step 1/3  Checking the Russian locale $LOCALE"
if locale -a 2>/dev/null | grep -qi "^${LOCALE}\$"; then
    ok "Locale $LOCALE is available in the system"
else
    warn "Locale $LOCALE not found in 'locale -a' - the menu may stay in English."
fi

# -------------------------------------------------------- 2. translation ----
step "Step 2/3  Checking the Russian mc translation"
if [ -f "$MO" ]; then
    ok "Translation file found: $MO"
else
    warn "Translation $MO is missing."
    warn "The mc package was built without NLS - the menu will stay in English,"
    warn "but Cyrillic input and display (file names, editor) will work."
fi

# -------------------------------------------------------- 3. wrapper --------
step "Step 3/3  Creating the wrapper $WRAPPER"
cat > "$WRAPPER" <<'EOF'
#!/bin/sh
# Launch Midnight Commander with a Russian interface (ru_RU.UTF-8).
# Created by mc-russian.sh. Removed by uninstall-mc.sh.
exec env LANG=ru_RU.UTF-8 LC_ALL=ru_RU.UTF-8 LC_CTYPE=ru_RU.UTF-8 \
    /usr/local/bin/mc "$@"
EOF
chmod 0755 "$WRAPPER"
ok "Wrapper created"

printf '\n'
ok "Russian localization complete."
info "Launch Russian mc:  ${C_BOLD}mcru${C_RESET}   (in tcsh run ${C_BOLD}rehash${C_RESET} first)"
info "One-off in the current tcsh session:  ${C_BOLD}setenv LANG ${LOCALE}${C_RESET} ; mc"
warn "Your terminal / SSH client (PuTTY, etc.) must run in UTF-8 encoding."
