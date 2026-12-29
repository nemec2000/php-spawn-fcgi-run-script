#!/bin/bash
#
# php-fastcgi — управление PHP FastCGI / PHP-FPM
# Современная замена старого php5-spawn.sh (spawn-fcgi + php5-cgi)
#
# Поддерживает:
#   • PHP-FPM (рекомендуемый способ для современных PHP)
#   • Управление через systemd (предпочтительно)
#   • Откат на SysV-стиль сервис, если systemd недоступен
#   • Несколько версий PHP одновременно
#   • Проверку конфигурации перед перезапуском
#
# Использование:
#   sudo ./php-fastcgi.sh {start|stop|restart|reload|status|configtest|version}
#
# Переменные окружения (опционально):
#   PHP_VERSION   — версия PHP (по умолчанию: 8.2)
#   PHP_USER      — пользователь для пулов (по умолчанию: www-data)
#   PHP_GROUP     — группа (по умолчанию: www-data)
#   PHP_BIND      — TCP-адрес (по умолчанию: 127.0.0.1:9000)
#   PHP_SOCKET    — путь к UNIX-сокету (по умолчанию: /run/php/phpX.X-fpm.sock)
#   PHP_USE_SOCKET — использовать сокет вместо TCP (true/false, по умолчанию: true)
#

set -euo pipefail

# ---------------------------------------------------------------------------
# Конфигурация по умолчанию
# ---------------------------------------------------------------------------
PHP_VERSION="${PHP_VERSION:-8.2}"
PHP_USER="${PHP_USER:-www-data}"
PHP_GROUP="${PHP_GROUP:-www-data}"
PHP_BIND="${PHP_BIND:-127.0.0.1:9000}"
PHP_USE_SOCKET="${PHP_USE_SOCKET:-true}"

PHP_FPM_BIN="/usr/sbin/php-fpm${PHP_VERSION}"
PHP_FPM_CONF="/etc/php/${PHP_VERSION}/fpm/php-fpm.conf"
PHP_FPM_POOL_CONF="/etc/php/${PHP_VERSION}/fpm/pool.d/www.conf"
PID_FILE="/run/php/php${PHP_VERSION}-fpm.pid"
SOCKET_FILE="/run/php/php${PHP_VERSION}-fpm.sock"

SERVICE_NAME="php${PHP_VERSION}-fpm"

# ---------------------------------------------------------------------------
# Вспомогательные функции
# ---------------------------------------------------------------------------
log()  { echo "[php-fastcgi] $*"; }
err()  { echo "[php-fastcgi] ОШИБКА: $*" >&2; }

check_root() {
    if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
        err "Требуются права root. Запустите с sudo."
        exit 1
    fi
}

check_installed() {
    if [[ ! -x "$PHP_FPM_BIN" ]]; then
        err "Бинарник php-fpm не найден: $PHP_FPM_BIN"
        err "Установите пакет: sudo apt install php${PHP_VERSION}-fpm"
        exit 1
    fi
}

configtest() {
    log "Проверка конфигурации PHP-FPM ($PHP_VERSION)..."
    if ! "$PHP_FPM_BIN" -t 2>&1; then
        err "Проверка конфигурации не пройдена."
        return 1
    fi
    log "Конфигурация корректна."
}

is_systemd() {
    [[ -d /run/systemd/system ]]
}

is_running() {
    if is_systemd; then
        systemctl is-active --quiet "$SERVICE_NAME" 2>/dev/null
    else
        service "$SERVICE_NAME" status >/dev/null 2>&1
    fi
}

# ---------------------------------------------------------------------------
# Команды
# ---------------------------------------------------------------------------
cmd_start() {
    check_root
    check_installed
    configtest || return 1

    if is_running; then
        log "Уже запущено ($SERVICE_NAME)."
        return 0
    fi

    if is_systemd; then
        log "Запуск через systemd: $SERVICE_NAME"
        systemctl start "$SERVICE_NAME"
        systemctl enable "$SERVICE_NAME" 2>/dev/null || true
    else
        log "Запуск через SysV-сервис: $SERVICE_NAME"
        service "$SERVICE_NAME" start
    fi

    log "Готово. Статус:"
    cmd_status
}

cmd_stop() {
    check_root
    if ! is_running; then
        log "Не запущено ($SERVICE_NAME)."
        return 0
    fi

    if is_systemd; then
        log "Остановка через systemd: $SERVICE_NAME"
        systemctl stop "$SERVICE_NAME"
    else
        log "Остановка через SysV-сервис: $SERVICE_NAME"
        service "$SERVICE_NAME" stop
    fi

    log "Остановлено."
}

cmd_restart() {
    cmd_stop
    sleep 1
    cmd_start
}

cmd_reload() {
    check_root
    check_installed
    configtest || return 1

    if is_systemd; then
        log "Перезагрузка конфигурации через systemd: $SERVICE_NAME"
        systemctl reload "$SERVICE_NAME"
    else
        log "Перезагрузка конфигурации через SysV-сервис: $SERVICE_NAME"
        service "$SERVICE_NAME" reload
    fi
    log "Конфигурация перезагружена."
}

cmd_status() {
    if is_systemd; then
        systemctl status "$SERVICE_NAME" --no-pager || true
    else
        service "$SERVICE_NAME" status || true
    fi
}

cmd_version() {
    if [[ -x "$PHP_FPM_BIN" ]]; then
        "$PHP_FPM_BIN" --version
    else
        echo "PHP-FPM версия $PHP_VERSION (бинарник не найден: $PHP_FPM_BIN)"
    fi
}

# ---------------------------------------------------------------------------
# Точка входа
# ---------------------------------------------------------------------------
usage() {
    cat <<EOF
Использование: $0 {start|stop|restart|reload|status|configtest|version}

Команды:
  start        Запустить PHP-FPM
  stop         Остановить PHP-FPM
  restart      Перезапустить PHP-FPM
  reload       Перезагрузить конфигурацию (без остановки)
  status       Показать статус сервиса
  configtest   Проверить конфигурацию
  version      Показать версию PHP-FPM

Переменные окружения:
  PHP_VERSION   Версия PHP (по умолчанию: 8.2)
  PHP_USER      Пользователь пулов (по умолчанию: www-data)
  PHP_GROUP     Группа пулов (по умолчанию: www-data)
  PHP_BIND      TCP-адрес (по умолчанию: 127.0.0.1:9000)
  PHP_SOCKET    Путь к UNIX-сокету
  PHP_USE_SOCKET Использовать сокет (true/false, по умолчанию: true)

Пример:
  sudo PHP_VERSION=8.3 ./php-fastcgi.sh restart
EOF
}

case "${1:-}" in
    start)        cmd_start ;;
    stop)         cmd_stop ;;
    restart)      cmd_restart ;;
    reload)       cmd_reload ;;
    status)       cmd_status ;;
    configtest)   configtest ;;
    version)      cmd_version ;;
    *)            usage; exit 1 ;;
esac

exit 0
