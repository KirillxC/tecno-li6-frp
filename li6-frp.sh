#!/usr/bin/env bash
# Tecno Pova 6 Neo 4G (LI6 / MT6789) FRP helper.
# Работает через serial preloader и официальный подписанный DA_BR.bin.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MTKCLIENT_DIR="${MTKCLIENT_DIR:-$SCRIPT_DIR/mtkclient}"
PYTHON="${PYTHON:-$MTKCLIENT_DIR/.venv/bin/python}"
DA_BR="${DA_BR:-$MTKCLIENT_DIR/fw/DA_BR.bin}"
WORK_DIR="${WORK_DIR:-$SCRIPT_DIR/work}"
LOG_DIR="$WORK_DIR/logs"
BACKUP_FILE="$WORK_DIR/frp_backup.bin"
VERIFY_FILE="$WORK_DIR/frp_after.bin"

usage() {
  cat <<'EOF'
Использование: ./li6-frp.sh <команда>

Команды:
  printgpt   прочитать и показать таблицу разделов (ничего не пишет)
  backup     прочитать раздел frp в work/frp_backup.bin
             (не перезаписывает существующий бэкап без FORCE=1)
  erase      стереть раздел frp; требует существующий work/frp_backup.bin
  verify     прочитать раздел frp в work/frp_after.bin для проверки

Порядок: printgpt -> backup -> erase -> verify.

Настройки через переменные окружения:
  DA_BR=/path/to/DA_BR.bin   путь к официальному DA из стоковой прошивки LI6
  MTKCLIENT_DIR=...          путь к пропатченному mtkclient (по умолчанию ./mtkclient)
  PYTHON=...                 python из venv mtkclient
  WORK_DIR=...               каталог для бэкапов и логов (по умолчанию ./work)
EOF
}

fail() {
  echo "[!] $*" >&2
  exit 1
}

run_mtk() {
  local name="$1"
  shift

  mkdir -p "$LOG_DIR" "$MTKCLIENT_DIR/logs"
  local clean_log="$LOG_DIR/${name}_clean.log"
  : > "$clean_log"
  : > "$MTKCLIENT_DIR/logs/log.txt"

  echo "[*] Запускай ДО подключения телефона. Жду preloader..."
  echo "[*] Permission denied первые секунды — это гонка udev, mtkclient повторит."

  (
    cd "$MTKCLIENT_DIR"
    "$PYTHON" -u mtk.py "$@" --serialport --loader "$DA_BR" --skipwdt --debugmode 2>&1
  ) \
    | sed -u 's/\x1b\[[0-9;]*m//g' \
    | grep --line-buffered -avE '^Traceback|^[[:space:]]+File "|^[[:space:]]+\^|write failed|^DeviceClass$|^$|^DeviceClass - \[LIB\]: (TX:|RX:|SERIAL |Got port|Port is already)|not in detected ports' \
    | tee "$clean_log"

  echo "[+] Лог: $clean_log"
}

check_env() {
  [[ -f "$MTKCLIENT_DIR/mtk.py" ]] || fail "mtkclient не найден в $MTKCLIENT_DIR. Запусти ./setup.sh или задай MTKCLIENT_DIR."
  [[ -x "$PYTHON" ]] || fail "Python из venv не найден: $PYTHON. Запусти ./setup.sh."
  [[ -f "$DA_BR" ]] || fail "DA_BR.bin не найден: $DA_BR. Положи его из своей прошивки и задай DA_BR=/path/to/DA_BR.bin."
}

if [[ $# -lt 1 ]]; then
  usage
  exit 2
fi

ACTION="$1"
shift

case "$ACTION" in
  -h|--help|help)
    usage
    exit 0
    ;;
  printgpt|backup|erase|verify)
    check_env
    ;;
  *)
    echo "[!] Неизвестная команда: $ACTION" >&2
    usage >&2
    exit 2
    ;;
esac

case "$ACTION" in
  printgpt)
    run_mtk printgpt printgpt
    ;;
  backup)
    mkdir -p "$WORK_DIR"
    if [[ -e "$BACKUP_FILE" && "${FORCE:-0}" != "1" ]]; then
      fail "Бэкап уже существует: $BACKUP_FILE (удали его или запусти с FORCE=1)."
    fi
    run_mtk backup r frp "$BACKUP_FILE"
    ;;
  erase)
    [[ -s "$BACKUP_FILE" ]] || fail "Нет бэкапа $BACKUP_FILE. Сначала выполни: ./li6-frp.sh backup"
    run_mtk erase e frp
    ;;
  verify)
    run_mtk verify r frp "$VERIFY_FILE"
    ;;
esac
