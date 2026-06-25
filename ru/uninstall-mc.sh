#!/bin/sh
#
# uninstall-mc.sh - полное удаление Midnight Commander с pfSense 2.7.2
#                   без следов установки.
#
# Удаляет: пакет mc, его осиротевшие зависимости (pkg autoremove),
#          обёртку русификации /usr/local/bin/mcru, пользовательские
#          конфиги mc (~/.config/mc, ~/.local/share/mc, ~/.cache/mc),
#          и временный репозиторий FreeBSD, если он остался.
#
# Запуск:           sh uninstall-mc.sh
# Предпросмотр:      sh uninstall-mc.sh -n      (ничего не удаляет, только показывает)
#
set -u

WRAPPER="/usr/local/bin/mcru"
REPO_FILE="/usr/local/etc/pkg/repos/FreeBSD_tmp.conf"

DRY=0
case "${1:-}" in
    -n|--dry-run) DRY=1 ;;
    "" ) ;;
    * ) printf 'Неизвестный параметр: %s\nИспользование: %s [-n|--dry-run]\n' "$1" "$0" >&2; exit 2 ;;
esac

# ---------------------------------------------------------------- цвета -----
if [ -t 1 ]; then
    ESC=$(printf '\033')
    C_RESET="${ESC}[0m";    C_RED="${ESC}[1;31m";  C_GREEN="${ESC}[1;32m"
    C_YELLOW="${ESC}[1;33m"; C_BLUE="${ESC}[1;34m"; C_CYAN="${ESC}[1;36m"
    C_BOLD="${ESC}[1m"
else
    C_RESET=; C_RED=; C_GREEN=; C_YELLOW=; C_BLUE=; C_CYAN=; C_BOLD=
fi
info() { printf '%s[ИНФО]%s %s\n' "$C_CYAN"   "$C_RESET" "$*"; }
ok()   { printf '%s[ OK ]%s %s\n' "$C_GREEN"  "$C_RESET" "$*"; }
warn() { printf '%s[ВНИМ]%s %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
err()  { printf '%s[ОШИБ]%s %s\n' "$C_RED"    "$C_RESET" "$*" >&2; }
step() { printf '\n%s==>%s %s%s%s\n'   "$C_BLUE" "$C_RESET" "$C_BOLD" "$*" "$C_RESET"; }

# rm с учётом режима предпросмотра
do_rm() {
    if [ "$DRY" -eq 1 ]; then
        info "(предпросмотр) rm -rf $1"
    else
        rm -rf "$1" && ok "Удалено: $1"
    fi
}

# ------------------------------------------------------------- проверки -----
if [ "$(id -u)" -ne 0 ]; then
    err "Запустите скрипт от root."
    exit 1
fi

if [ "$DRY" -eq 1 ]; then
    printf '%sПредпросмотр удаления mc (ничего не будет удалено)%s\n' "$C_BOLD" "$C_RESET"
else
    printf '%sУдаление Midnight Commander и следов установки%s\n' "$C_BOLD" "$C_RESET"
fi

# ------------------------------------------------------- 1. пакет mc --------
step "Шаг 1/4  Удаляю пакет mc"
if pkg info -e mc 2>/dev/null; then
    if [ "$DRY" -eq 1 ]; then
        info "(предпросмотр) pkg delete -y mc"
    else
        if pkg delete -y mc; then ok "Пакет mc удалён"; else err "Не удалось удалить mc"; fi
    fi
else
    info "Пакет mc не установлен - пропускаю."
fi

# ------------------------------------------------------- 2. зависимости -----
step "Шаг 2/4  Удаляю осиротевшие зависимости (autoremove)"
if [ "$DRY" -eq 1 ]; then
    pkg autoremove -n
else
    pkg autoremove -y && ok "Зависимости удалены"
fi

# ------------------------------------------------------- 3. обёртка ---------
step "Шаг 3/4  Убираю обёртку русификации"
if [ -f "$WRAPPER" ]; then
    do_rm "$WRAPPER"
else
    info "Обёртка $WRAPPER отсутствует - пропускаю."
fi

# ------------------------------------------------------- 4. следы -----------
step "Шаг 4/4  Чищу пользовательские конфиги и временные файлы"
HOMEDIR="${HOME:-/root}"
for d in "$HOMEDIR/.config/mc" "$HOMEDIR/.local/share/mc" "$HOMEDIR/.cache/mc"; do
    [ -e "$d" ] && do_rm "$d"
done
[ -e "$REPO_FILE" ] && do_rm "$REPO_FILE"

# ------------------------------------------------------- итог ---------------
printf '\n'
if [ "$DRY" -eq 1 ]; then
    info "Это был предпросмотр. Запустите без -n для реального удаления."
else
    ok "mc и следы установки удалены."
    info "В консоли root (tcsh) выполните ${C_BOLD}rehash${C_RESET}, чтобы забыть путь к mc."
fi
