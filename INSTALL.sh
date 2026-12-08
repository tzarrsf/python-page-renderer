#!/bin/bash
set -e

cd "$(dirname "$0")"

MINIMUM_VERSION_REQUIRED="3.13"
VENV_DIR=".venv"
PY="python3"
VENV_TRIES=0
VENV_MAX_TRIES=3

echo "[*] Installation process started"
echo ""

echo "[>] Checking Python $MINIMUM_VERSION_REQUIRED+..."
if ! command -v $PY &> /dev/null; then
    echo "[x] Python $MINIMUM_VERSION_REQUIRED or higher was not found."
    echo ""
    exit 1
fi

$PY --version

PYTHON_VERSION=$($PY -c 'import sys; print(".".join(map(str, sys.version_info[:2])))')
REQUIRED_VERSION=$(echo "$MINIMUM_VERSION_REQUIRED" | cut -d. -f1-2)

if [ "$(printf '%s\n' "$REQUIRED_VERSION" "$PYTHON_VERSION" | sort -V | head -n1)" != "$REQUIRED_VERSION" ]; then
    echo "[x] Python $MINIMUM_VERSION_REQUIRED or higher was not found."
    echo ""
    exit 1
fi

echo "[>] Preparing virtual environment..."

while [ $VENV_TRIES -lt $VENV_MAX_TRIES ]; do
    if [ ! -d "$VENV_DIR" ]; then
        break
    fi

    rm -rf "$VENV_DIR" 2>/dev/null || true
    sleep 0.1

    if [ ! -d "$VENV_DIR" ]; then
        break
    fi

    VENV_TRIES=$((VENV_TRIES + 1))
    if [ $VENV_TRIES -gt $VENV_MAX_TRIES ]; then
        echo "[x] Could not remove $VENV_DIR after $VENV_MAX_TRIES attempts."
        echo ""
        exit 1
    fi

    echo "[i] $VENV_DIR is locked. Killing Python processes, attempt $VENV_TRIES of $VENV_MAX_TRIES..."
    pkill -f python 2>/dev/null || true
    echo "[i] Waiting 3 seconds..."
    sleep 3
done

echo "[>] Creating virtual environment in $VENV_DIR..."
$PY -m venv "$VENV_DIR"
if [ $? -ne 0 ]; then
    echo "[x] Failed to create virtual environment."
    echo ""
    exit 1
fi

VENV_PY="$VENV_DIR/bin/python"

echo "[>] Upgrading pip..."
"$VENV_PY" -m pip install --upgrade pip wheel setuptools
if [ $? -ne 0 ]; then
    echo "[x] Failed to upgrade pip."
    echo ""
    exit 1
fi

echo "[>] Installing requirements..."
"$VENV_PY" -m pip install -r requirements.txt
if [ $? -ne 0 ]; then
    echo "[x] Failed to install requirements."
    echo ""
    exit 1
fi

echo "[>] Installing playwright for Chromium..."
"$VENV_PY" -m playwright install chromium
if [ $? -ne 0 ]; then
    echo "[x] Failed to install playwright."
    echo ""
    exit 1
fi

echo "[+] Installation complete."
echo ""
echo "[i] Virtual environment created in: $VENV_DIR"
echo "[i] To use the venv, run:"
echo "    ./$VENV_DIR/bin/python main.py"
echo "    or"
echo "    ./$VENV_DIR/bin/python worker.py SHEET_ID"
echo ""
echo "[i] For debug mode (saves artifacts to debug_artifacts/ folder):"
echo "    ./$VENV_DIR/bin/python main.py --debug"
echo "    or"
echo "    ./$VENV_DIR/bin/python worker.py SHEET_ID --debug"
echo ""
