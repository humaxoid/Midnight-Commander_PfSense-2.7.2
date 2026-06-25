#!/bin/sh
#
# mc-russian.sh - русификация Midnight Commander на pfSense 2.7.2
#
# Создаёт обёртку /usr/local/bin/mcru, которая запускает mc с русской
# локалью ru_RU.UTF-8 (русское меню + корректный ввод/отображение кириллицы).
# Исходный пакет mc не трогается, изменения легко откатываются (uninstall-mc.sh).
#
# Запуск:  sh mc-russian.sh
#
set -u

WRAPPER="/usr/local/bin/mcru"
MO="/usr/local/share/locale/ru/LC_MESSAGES/mc.mo"
LOCALE="ru_RU.UTF-8"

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

# ------------------------------------------------------------- проверки -----
if [ "$(id -u)" -ne 0 ]; then
    err "Запустите скрипт от root."
    exit 1
fi

if ! pkg info -e mc 2>/dev/null; then
    err "mc не установлен. Сначала запустите install-mc.sh"
    exit 1
fi

printf '%sРусификация Midnight Commander%s\n' "$C_BOLD" "$C_RESET"

# ------------------------------------------------------- 1. локаль ----------
step "Шаг 1/3  Проверяю русскую локаль $LOCALE"
if locale -a 2>/dev/null | grep -qi "^${LOCALE}\$"; then
    ok "Локаль $LOCALE доступна в системе"
else
    warn "Локаль $LOCALE не найдена в 'locale -a' - меню может остаться английским."
fi

# ------------------------------------------------------- 2. перевод ---------
step "Шаг 2/3  Проверяю русский перевод mc"
if [ -f "$MO" ]; then
    ok "Файл перевода найден: $MO"
else
    warn "Перевод $MO отсутствует."
    warn "Пакет mc собран без NLS - меню останется английским, но ввод и"
    warn "отображение кириллицы (имена файлов, редактор) работать будут."
fi

# ------------------------------------------------------- 3. обёртка ---------
step "Шаг 3/3  Создаю обёртку $WRAPPER"
cat > "$WRAPPER" <<'EOF'
#!/bin/sh
# Запуск Midnight Commander с русским интерфейсом (ru_RU.UTF-8).
# Создан скриптом mc-russian.sh. Удаляется через uninstall-mc.sh.
exec env LANG=ru_RU.UTF-8 LC_ALL=ru_RU.UTF-8 LC_CTYPE=ru_RU.UTF-8 \
    /usr/local/bin/mc "$@"
EOF
chmod 0755 "$WRAPPER"
ok "Обёртка создана"

printf '\n'
ok "Русификация завершена."
info "Запуск русского mc:  ${C_BOLD}mcru${C_RESET}   (в tcsh сначала выполните ${C_BOLD}rehash${C_RESET})"
info "Разово в текущей сессии tcsh можно и так:  ${C_BOLD}setenv LANG ${LOCALE}${C_RESET} ; mc"
warn "Терминал/SSH-клиент (PuTTY, и т.п.) должен работать в кодировке UTF-8."
