#!/usr/bin/env bash
# Clone mtkclient, apply the LI6 / Transsion DA patch and install dependencies.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MTKCLIENT_DIR="${MTKCLIENT_DIR:-$SCRIPT_DIR/mtkclient}"
MTKCLIENT_REPO="${MTKCLIENT_REPO:-https://github.com/bkerler/mtkclient.git}"
MTKCLIENT_REF="${MTKCLIENT_REF:-f591dcf}"
PATCH="$SCRIPT_DIR/patches/mtkclient-li6.patch"

if [[ ! -d "$MTKCLIENT_DIR/.git" ]]; then
  echo "[*] Клонирую mtkclient в $MTKCLIENT_DIR"
  mkdir -p "$(dirname -- "$MTKCLIENT_DIR")"
  git clone "$MTKCLIENT_REPO" "$MTKCLIENT_DIR"
  git -C "$MTKCLIENT_DIR" checkout "$MTKCLIENT_REF"
fi

if git -C "$MTKCLIENT_DIR" apply --reverse --check "$PATCH" >/dev/null 2>&1; then
  echo "[*] Патч уже применён."
elif git -C "$MTKCLIENT_DIR" apply --check "$PATCH" >/dev/null 2>&1; then
  git -C "$MTKCLIENT_DIR" apply "$PATCH"
  echo "[+] Патч применён."
else
  echo "[!] Не удалось применить патч к $MTKCLIENT_DIR." >&2
  echo "    Ожидается mtkclient на коммите $MTKCLIENT_REF без локальных правок." >&2
  exit 1
fi

if [[ ! -x "$MTKCLIENT_DIR/.venv/bin/python" ]]; then
  echo "[*] Создаю venv"
  python3 -m venv "$MTKCLIENT_DIR/.venv"
fi

echo "[*] Устанавливаю зависимости"
"$MTKCLIENT_DIR/.venv/bin/python" -m pip install --quiet --upgrade pip wheel setuptools
"$MTKCLIENT_DIR/.venv/bin/python" -m pip install --quiet -r "$MTKCLIENT_DIR/requirements.txt"

echo "[+] Готово."
echo "    Теперь укажи DA_BR.bin из своей стоковой прошивки:"
echo "    export DA_BR=/path/to/DA_BR.bin"
