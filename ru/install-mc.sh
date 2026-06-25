#!/bin/sh
#
# install-mc.sh - установка GNU Midnight Commander (mc) на pfSense 2.7.2
#
# Ставит mc из репозитория FreeBSD 14 (quarterly), временно подключая его,
# и СРАЗУ отключает обратно. Если pkg в процессе обновит сам себя до версии
# FreeBSD (что ломает менеджер пакетов pfSense) - скрипт автоматически
# откатывает pkg к штатной версии pfSense.
#
# Запуск:  sh install-mc.sh
#
set -u

REPO_FILE="/usr/local/etc/pkg/repos/FreeBSD_tmp.conf"
FREEBSD_URL="pkg+http://pkg.FreeBSD.org/FreeBSD:14:amd64/quarterly"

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

cleanup() { rm -f "$REPO_FILE"; }
trap cleanup EXIT INT TERM

# ------------------------------------------------------------- проверки -----
if [ "$(id -u)" -ne 0 ]; then
    err "Запустите скрипт от root."
    exit 1
fi

printf '%s' "$C_BOLD"
printf 'Установка GNU Midnight Commander на pfSense 2.7.2\n'
printf '%s' "$C_RESET"

if pkg info -e mc 2>/dev/null; then
    ok "mc уже установлен: $(mc --version 2>/dev/null | head -1)"
    info "Делать нечего. Для удаления используйте uninstall-mc.sh"
    exit 0
fi

ORIG_PKG=$(pkg -v 2>/dev/null)
info "Текущая версия pkg: ${ORIG_PKG:-неизвестно}"

# ------------------------------------------------------- 1. репозиторий -----
step "Шаг 1/5  Подключаю временный репозиторий FreeBSD 14 (quarterly)"
mkdir -p "$(dirname "$REPO_FILE")"
printf 'FreeBSD_tmp: {\n  url: "%s",\n  mirror_type: "srv",\n  enabled: yes\n}\n' \
    "$FREEBSD_URL" > "$REPO_FILE"
ok "Репозиторий записан: $REPO_FILE"

# ------------------------------------------------------- 2. обновление ------
step "Шаг 2/5  Обновляю каталог пакетов"
if ! env IGNORE_OSVERSION=yes ASSUME_ALWAYS_YES=yes pkg update; then
    err "Не удалось обновить каталог пакетов. Проверьте интернет/DNS."
    exit 1
fi
ok "Каталог обновлён"

# ------------------------------------------------------- 3. установка -------
step "Шаг 3/5  Устанавливаю mc и зависимости"
if ! env IGNORE_OSVERSION=yes ASSUME_ALWAYS_YES=yes pkg install mc; then
    err "Установка mc не удалась."
    exit 1
fi
ok "Пакет mc установлен"

# ------------------------------------------------------- 4. отключаю репу ---
step "Шаг 4/5  Отключаю временный репозиторий FreeBSD"
cleanup
trap - EXIT INT TERM
ok "Репозиторий FreeBSD удалён"

# pkg мог обновить сам себя до версии FreeBSD - откатываем к версии pfSense
NEW_PKG=$(pkg -v 2>/dev/null)
if [ -n "$ORIG_PKG" ] && [ "$NEW_PKG" != "$ORIG_PKG" ]; then
    warn "pkg обновился сам ($ORIG_PKG -> $NEW_PKG) - это ломает менеджер пакетов pfSense."
    info "Откатываю pkg к штатной версии pfSense..."
    if env IGNORE_OSVERSION=yes ASSUME_ALWAYS_YES=yes pkg-static install -f pkg; then
        rm -f /usr/local/etc/pkg.conf
        ok "pkg возвращён к версии $(pkg -v)"
    else
        err "Не удалось откатить pkg! Выполните вручную: pkg-static install -f pkg"
    fi
else
    info "pkg не менялся ($NEW_PKG) - откат не требуется."
fi

# ------------------------------------------------------- 5. проверка --------
step "Шаг 5/5  Финальная проверка"
pkg update >/dev/null 2>&1
if pkg info -e mc 2>/dev/null; then
    ok "Готово: $(mc --version | head -1)"
    printf '\n'
    info "В консоли root (tcsh) выполните ${C_BOLD}rehash${C_RESET}, чтобы команда mc стала видна,"
    info "либо запускайте по полному пути: /usr/local/bin/mc"
    info "Русский интерфейс: запустите mc-russian.sh"
    warn "НИКОГДА не запускайте 'pkg upgrade' - он снова подменит pkg и системные библиотеки."
    warn "После обновления прошивки pfSense mc исчезнет - поставьте заново этим скриптом."
else
    err "mc не обнаружен после установки."
    exit 1
fi
