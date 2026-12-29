# php-fastcgi

Управление PHP FastCGI / PHP-FPM на современных Linux (Ubuntu, Debian и derivatives).

Скрипт заменяет устаревший `php5-spawn.sh` (spawn-fcgi + php5-cgi) и упрощает работу с **PHP-FPM** — стандартным способом запуска PHP под FastCGI начиная с PHP 7.x.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Shell](https://img.shields.io/badge/Language-Shell-green.svg)](https://www.gnu.org/software/bash/)

---

## Возможности

* ✅ Управление PHP-FPM (запуск, остановка, перезапуск, перезагрузка конфигурации)
* ✅ Поддержка нескольких версий PHP одновременно
* ✅ Интеграция с **systemd** (предпочтительный способ на современных дистрибутивах)
* ✅ Откат на SysV-сервис (`service`), если systemd недоступен
* ✅ Проверка конфигурации перед перезапуском (`configtest`)
* ✅ Гибкая настройка через переменные окружения
* ✅ Готовый systemd unit-файл в репозитории

---

## Требования

| Компонент | Минимальная версия |
|-----------|-------------------|
| Bash | 4.0+ |
| PHP-FPM | 7.4+ (рекомендуется 8.2+) |
| systemd | при наличии (Ubuntu 16.04+, Debian 8+) |

## Установка

### 1. Установите PHP-FPM

```bash
# Ubuntu / Debian
sudo apt update
sudo apt install php8.2-fpm php8.2-cli php8.2-common
```

Замените `8.2` на нужную версию PHP (например, `8.1`, `8.3`, `8.4`).

### 2. Склонируйте репозиторий

```bash
git clone https://github.com/nemec2000/php-spawn-fcgi-run-script.git
cd php-spawn-fcgi-run-script
chmod +x php-fastcgi.sh
```

### 3. Настройте окружение (опционально)

Создайте файл `.env` или экспортируйте переменные перед запуском:

```bash
export PHP_VERSION=8.2
export PHP_USER=www-data
export PHP_GROUP=www-data
export PHP_BIND=127.0.0.1:9000
export PHP_USE_SOCKET=true
```

## Использование

### Команды скрипта

| Команда | Описание |
|---------|----------|
| `start` | Запустить PHP-FPM |
| `stop` | Остановить PHP-FPM |
| `restart` | Перезапустить PHP-FPM |
| `reload` | Перезагрузить конфигурацию без остановки |
| `status` | Показать статус сервиса |
| `configtest` | Проверить конфигурацию PHP-FPM |
| `version` | Показать версию PHP-FPM |

### Примеры

```bash
# Запуск PHP-FPM версии 8.2
sudo PHP_VERSION=8.2 ./php-fastcgi.sh start

# Проверить конфигурацию перед перезапуском
sudo ./php-fastcgi.sh configtest

# Перезагрузить конфигурацию (например, после правки php.ini)
sudo ./php-fastcgi.sh reload

# Посмотреть статус
sudo ./php-fastcgi.sh status

# Полная перезагрузка
sudo ./php-fastcgi.sh restart
```

### Управление через systemd (рекомендуется)

Если в системе работает systemd, скрипт автоматически использует `systemctl`. Вы также можете управлять сервисом напрямую:

```bash
sudo systemctl start php8.2-fpm
sudo systemctl stop php8.2-fpm
sudo systemctl restart php8.2-fpm
sudo systemctl status php8.2-fpm
sudo systemctl enable php8.2-fpm   # автозапуск при старте системы
```

Unit-файл: `php-fastcgi.service` (скопируйте в `/etc/systemd/system/` и замените `@PHP_VERSION@` на нужную версию).

---

## Конфигурация PHP-FPM

Основные файлы конфигурации:

```
/etc/php/8.2/fpm/php-fpm.conf          # głównый конфиг
/etc/php/8.2/fpm/pool.d/www.conf       # пул www
/etc/php/8.2/fpm/pool.d/               # дополнительные пулы
```

Ключевые параметры в `www.conf`:

```ini
listen = 127.0.0.1:9000        ; или listen = /run/php/php8.2-fpm.sock
listen.owner = www-data
listen.group = www-data
user = www-data
group = www-data
pm = dynamic
pm.max_children = 50
pm.start_servers = 5
pm.min_spare_servers = 5
pm.max_spare_servers = 35
```

После изменений выполните:

```bash
sudo ./php-fastcgi.sh reload
```

---

## Системные требования и права

Скрипт должен запускаться от имени `root` (через `sudo`), так как управление системными сервисами требует привилегий.

Пользователь `www-data` должен существовать в системе (создаётся автоматически при установке пакетов `php*-fpm` и `apache2`/`nginx`).

---

## Миграция со старого php5-spawn.sh

| Старое (php5-cgi) | Новое (PHP-FPM) |
|-------------------|-----------------|
| `/usr/bin/php5-cgi` | `/usr/sbin/php-fpm8.2` |
| `spawn-fcgi` | встроенный в PHP-FPM |
| `start-stop-daemon` | `systemctl` / `service` |
| `killall` | `systemctl stop` |
| Нет systemd | Полная поддержка systemd |

Старый скрипт ориентирован на **PHP 5**, который erreichte конца жизни (EOL) ещё в декабре 2018 года. Рекомендуется полный переход на PHP-FPM.

---

## Безопасность

* Не запускайте скрипт от имени обычного пользователя без `sudo`.
* Ограничьте доступ к сокету/порту PHP-FPM только локальным интерфейсам (`127.0.0.1` или UNIX-сокет).
* Используйте отдельные пулы для разных сайтов, если необходимо изолировать окружения.

---

## Лицензия

Распространяется под лицензией [MIT](LICENSE).

---

## Вклад

Пулреквесты и отчёты об ошибках приветствуются. Перед отправкой изменений пожалуйста проверяйте скрипт командой:

```bash
bash -n php-fastcgi.sh
```

---

## Автор

nemec2000 — https://github.com/nemec2000
