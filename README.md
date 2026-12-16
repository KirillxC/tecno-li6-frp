# Tecno Pova 6 Neo 4G (LI6 / MT6789) FRP helper

Скрипт-обёртка и патч для [mtkclient](https://github.com/bkerler/mtkclient), с которыми на **Tecno Pova 6 Neo 4G (LI6, MediaTek MT6789, Transsion DA)** получается:

- пройти DAA с официальным подписанным `DA_BR.bin` из стоковой прошивки;
- обойти SLA-проверку через `heapbait` и вручную зарегистрировать стандартные DA-команды Transsion;
- выполнить `printgpt`, сделать бэкап раздела `frp` и стереть его.

> Только для собственного устройства. Все действия с загрузчиком и разделами — на твой риск.

## Что в репозитории

- `li6-frp.sh` — один скрипт с командами `printgpt`, `backup`, `erase`, `verify`.
- `setup.sh` — клонирует `mtkclient`, применяет патч и ставит зависимости.
- `patches/mtkclient-li6.patch` — исправления для `mtkclient`.
- `LICENSE` — GPLv3 (как у `mtkclient`).

Бинарники прошивки, `DA_BR.bin`, бэкапы и логи в репозитории **не лежат**.

## Требования

- Linux с Python 3 и `git`.
- Выключенный телефон Tecno Pova 6 Neo 4G (LI6, MT6789).
- Официальный `DA_BR.bin`, извлечённый из **своей** стоковой прошивки LI6.
- Доступ к `/dev/ttyACM*` (обычно пользователь должен быть в группе `uucp` или `dialout`).

## Установка

```bash
git clone <URL-этого-репозитория> tecno-li6-frp
cd tecno-li6-frp
./setup.sh
export DA_BR=/path/to/DA_BR.bin
```

`setup.sh` клонирует `mtkclient` в `./mtkclient` на протестированный коммит `f591dcf`, применяет патч и создаёт `.venv`.

Если `mtkclient` уже есть в другом месте:

```bash
MTKCLIENT_DIR=/path/to/mtkclient ./setup.sh
```

## Использование

Перед каждым запуском:

1. Полностью выключи телефон (не оставляй в зарядке/Android).
2. Запусти нужную команду в терминале.
3. Дождись `Waiting for PreLoader VCOM` и подключи телефон **без кнопок**.
4. Если `Handshake failed` — зажми питание на 10–15 секунд, выключи телефон и повтори.

```bash
./li6-frp.sh printgpt   # посмотреть GPT, ничего не пишет
./li6-frp.sh backup     # frp -> work/frp_backup.bin
./li6-frp.sh erase      # стереть frp (только если бэкап уже есть)
./li6-frp.sh verify     # frp -> work/frp_after.bin для проверки
```

Порядок: `printgpt` → `backup` → `erase` → `verify`.

Особенности:

- Один запуск на одно полное выключение: после работы DA остаётся в RAM, повторный запуск без перезагрузки ломает протокол (`Wrong magic 3c3f786d`).
- `backup` не перезаписывает существующий `work/frp_backup.bin` без `FORCE=1`.
- `erase` откажется работать без непустого `work/frp_backup.bin`.
- Логи пишутся в `work/logs/`.
- Для проверки стирания сравни `work/frp_backup.bin` и `work/frp_after.bin`: в бэкапе должен быть блок FRP, в `frp_after.bin` — только служебные байты.

### Переменные окружения

| Переменная | Назначение | По умолчанию |
|---|---|---|
| `DA_BR` | путь к `DA_BR.bin` из стоковой прошивки | `./mtkclient/fw/DA_BR.bin` |
| `MTKCLIENT_DIR` | каталог `mtkclient` | `./mtkclient` |
| `PYTHON` | Python из venv | `./mtkclient/.venv/bin/python` |
| `WORK_DIR` | бэкапы и логи | `./work` |
| `FORCE` | `1` — разрешить перезапись бэкапа | `0` |

## Что исправлено в mtkclient

Патч `patches/mtkclient-li6.patch` против коммита `f591dcf`:

- `mtkclient/Library/DA/xmlflash/xml_lib.py`
  - `_read_exact()` с ожиданием и ретраями для serial-транспорта (иначе `usbread()` сразу возвращает пустые данные);
  - корректное чтение заголовка/приоритета/тела сообщения в `xread()`;
  - `DA.SLA=DISABLE` тоже считается отключённым SLA (DA Transsion отвечает `DISABLE`, а не `DISABLED`);
  - `formatflash()` больше не вызывает `get_response()` повторно после уже обработанного `send_command()`.
- `mtkclient/Library/Exploit/heapbait.py`
  - исправлена команда в `cmd_exp_call_func()`: `EXP-CALL-FUNC` вместо `EXP-PATCH-MEM`;
  - патч строки `DA.SLA` пишется по виртуальному адресу, а не по offset;
  - для Transsion DA (`b"Transsion" in da2`) принудительно вызывается функция регистрации всех команд после обхода SLA — штатно DA регистрирует их только после успешной SLA-аутентификации.

## Почему не подходит стандартный DA

У устройства включён `DAA`, поэтому универсальный `MTK_DA_V6.bin` падает с `DAA_SIG_VERIFY_FAILED`. Нужен подписанный `DA_BR.bin` именно из прошивки LI6. Его бинарник здесь не распространяется — возьми его из собственной стоковой прошивки.

## Лицензия

GPLv3, см. `LICENSE`. Эксплойт и большая часть кода принадлежат авторам `mtkclient`.
