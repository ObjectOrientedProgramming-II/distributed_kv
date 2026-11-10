#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MAELSTROM="$ROOT/tools/maelstrom"
VERSION="v0.2.3"
URL="https://github.com/jepsen-io/maelstrom/releases/download/$VERSION/maelstrom.tar.bz2"

# Install missing prerequisites on Ubuntu/Debian.
install_packages() {
  if ! command -v apt-get >/dev/null 2>&1; then
    echo "Install the missing packages manually (this script supports apt-get)." >&2
    exit 1
  fi
  local sudo_cmd=()
  if (( EUID != 0 )); then
    sudo_cmd=(sudo)
  fi
  "${sudo_cmd[@]}" apt-get update
  "${sudo_cmd[@]}" apt-get install -y "$@"
}

packages=()
command -v python3 >/dev/null 2>&1 || packages+=(python3 python3-venv)
command -v java >/dev/null 2>&1 || packages+=(openjdk-17-jdk)
command -v dot >/dev/null 2>&1 || packages+=(graphviz)
command -v gnuplot >/dev/null 2>&1 || packages+=(gnuplot)
command -v curl >/dev/null 2>&1 || packages+=(curl)
command -v bzip2 >/dev/null 2>&1 || packages+=(bzip2)
if (( ${#packages[@]} )); then
  install_packages "${packages[@]}"
fi

# Create an isolated Python environment and install project requirements.
if ! python3 -m venv "$ROOT/.venv"; then
  rm -rf "$ROOT/.venv"
  install_packages python3-venv
  python3 -m venv "$ROOT/.venv"
fi
"$ROOT/.venv/bin/python" -m pip install -r "$ROOT/requirements.txt"

# Fetch the prebuilt (not source-code) Maelstrom release.
if [[ ! -x "$MAELSTROM/maelstrom" ]]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$tmp/unpacked" "$ROOT/tools"
  curl -fL --retry 3 "$URL" -o "$tmp/maelstrom.tar.bz2"
  tar -xjf "$tmp/maelstrom.tar.bz2" -C "$tmp/unpacked"

  launcher="$(find "$tmp/unpacked" -type f -name maelstrom -print -quit)"
  if [[ -z "$launcher" ]]; then
    echo "Could not find the Maelstrom launcher in the downloaded archive." >&2
    exit 1
  fi
  rm -rf "$MAELSTROM"
  mv "$(dirname "$launcher")" "$MAELSTROM"
  chmod +x "$MAELSTROM/maelstrom"
fi

chmod +x "$ROOT/main.py"
echo "Setup complete. Run:"
echo "  $MAELSTROM/maelstrom test -w echo --bin $ROOT/main.py --node-count 1 --time-limit 10"
