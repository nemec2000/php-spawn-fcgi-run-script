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
* ✅ Примеры конфигурации для Nginx и Apache

---

## Требования

| Компонент | Минимальная версия |
|-----------|-------------------|
| Bash | 4.0+ |
| PHP-FPM | 7.4+ (рекомендуется 8.2+) |
| systemd | при наличии (Ubuntu 16.04+, Debian 8+) |

---

## Быстрый старт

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
git checkout php-spawn-fcgi-run-script-2.0
chmod +x php-fastcgi.sh
```

### 3. Проверьте установку

```bash
sudo ./php-fastcgi.sh configtest
sudo ./php-fastcgi.sh version
```

### 4. Запустите PHP-FPM

```bash
sudo ./php-fastcgi.sh start
```

### 5. Добавьте в автозагрузку (рекомендуется)

```bash
sudo systemctl enable php8.2-fpm
```

---

## Использование скрипта

### Команды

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

# Узнать версию PHP-FPM
sudo ./php-fastcgi.sh version
```

### Управление через systemd (рекомендуется)

Если в системе работает systemd, скрипт автоматически использует `systemctl`. Вы также можете управлять сервисом напрямую:

```bash
sudo systemctl start php8.2-fpm
sudo systemctl stop php8.2-fpm
sudo systemctl restart php8.2-fpm
sudo systemctl status php8.2-fpm
sudo systemctl enable php8.2-fpm   # автозапуск при старте системы
sudo systemctl disable php8.2-fpm  # отключить автозапуск
```

Unit-файл: `php-fastcgi.service` — скопируйте в `/etc/systemd/system/` и замените `@PHP_VERSION@` на нужную версию, затем выполните:

```bash
sudo cp php-fastcgi.service /etc/systemd/system/php8.2-fpm.service
sudo sed -i 's/@PHP_VERSION@/8.2/g' /etc/systemd/system/php8.2-fpm.service
sudo systemctl daemon-reload
sudo systemctl enable php8.2-fpm
```

---

## Переменные окружения

| Переменная | Описание | По умолчанию |
|------------|----------|--------------|
| `PHP_VERSION` | Версия PHP | `8.2` |
| `PHP_USER` | Пользователь пулов | `www-data` |
| `PHP_GROUP` | Группа пулов | `www-data` |
| `PHP_BIND` | TCP-адрес (127.0.0.1:порт) | `127.0.0.1:9000` |
| `PHP_USE_SOCKET` | Использовать UNIX-сокет вместо TCP | `true` |
| `PHP_SOCKET` | Путь к UNIX-сокету | `/run/php/php{X.X}-fpm.sock` |

Пример использования:

```bash
sudo PHP_VERSION=8.3 PHP_USER=www-data ./php-fastcgi.sh restart
```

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
request_terminate_timeout = 300
```

После изменений выполните:

```bash
sudo ./php-fastcgi.sh reload
```

---

## Настройка веб-сервера

### Nginx

Добавьте в блок `server` вашего сайта:

```nginx
location ~ \.php$ {
    include snippets/fastcgi-php.conf;
    fastcgi_pass 127.0.0.1:9000;
    # или для сокета:
    # fastcgi_pass unix:/run/php/php8.2-fpm.sock;
    fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
    include fastcgi_params;
}
```

После изменений:

```bash
sudo nginx -t
sudo systemctl reload nginx
```

### Apache (mod_proxy_fcgi)

```apache
<FilesMatch "\.php$">
    SetHandler "proxy:fcgi://127.0.0.1:9000"
    # или для сокета:
    # SetHandler "proxy:unix:/run/php/php8.2-fpm.sock|fcgi://localhost"
</FilesMatch>
```

Включите модули:

```bash
sudo a2enmod proxy proxy_fcgi setenvif
sudo a2enconf php8.2-fpm
sudo systemctl restart apache2
```

---

## Миграция со старого php5-spawn.sh

| Старое (php5-cgi) | Новое (PHP-FPM) |
|-------------------|-----------------|
| `/usr/bin/php5-cgi` | `/usr/sbin/php-fpm8.2` |
| `spawn-fcgi` | встроенный в PHP-FPM |
| `start-stop-daemon` | `systemctl` / `service` |
| `killall` | `systemctl stop` |
| Нет systemd | Полная поддержка systemd |

Старый скрипт ориентирован на **PHP 5**, который достиг конца жизни (EOL) ещё в декабре 2018 года. Рекомендуется полный переход на PHP-FPM.

---

## Чеклист перед публикацией

- [ ] Установлен пакет `php{X.X}-fpm`
- [ ] Проверка конфигурации проходит: `sudo ./php-fastcgi.sh configtest`
- [ ] PHP-FPM запускается: `sudo ./php-fastcgi.sh start`
- [ ] Статус сервиса активен: `sudo ./php-fastcgi.sh status`
- [ ] Веб-сервер (Nginx/Apache) перенаправляет PHP-запросы на `127.0.0.1:9000`
- [ ] PHP-страница открывается в браузере без ошибок
- [ ] Сервис добавлен в автозагрузку: `sudo systemctl enable php{X.X}-fpm`

---

## Безопасность

* Не запускайте скрипт от имени обычного пользователя без `sudo`.
* Ограничьте доступ к сокету/порту PHP-FPM только локальным интерфейсам (`127.0.0.1` или UNIX-сокет).
* Используйте отдельные пулы для разных сайтов, если необходимо изолировать окружения.
* Закройте порт 9000 от внешнего доступа через firewall (ufw/iptables).

---

## Лицензия

Распространяется под лицензией [MIT](LICENSE).

---

## Вклад

Пулреквесты и отчёты об ошибках приветствуются. Перед отправкой изменений проверьте скрипт:

```bash
bash -n php-fastcgi.sh
```

---

## Автор

nemec2000 — https://github.com/nemec2000
