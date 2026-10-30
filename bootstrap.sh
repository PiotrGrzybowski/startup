#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
case "$(uname -s)" in
  Darwin) ;;
  Linux)
    if [[ ! -r /etc/os-release ]] || ! ( . /etc/os-release; [[ "$ID" == ubuntu ]] ); then
      echo "Only macOS and Ubuntu are supported." >&2; exit 1
    fi ;;
  *) echo "Only macOS and Ubuntu are supported." >&2; exit 1 ;;
esac
if [[ "$(id -u)" == 0 ]]; then
  echo "Run as your regular user; Ansible elevates package tasks when needed." >&2
  exit 1
fi
if ! command -v uv >/dev/null 2>&1; then
  if ! command -v curl >/dev/null 2>&1; then
    if [[ "$(uname -s)" == Linux ]]; then
      sudo apt-get update
      sudo apt-get install -y curl ca-certificates
    else
      echo "curl is required." >&2; exit 1
    fi
  fi
  installer="$(mktemp)"
  trap 'rm -f "$installer"' EXIT
  curl --fail --location --retry 3 https://astral.sh/uv/0.9.5/install.sh -o "$installer"
  UV_INSTALL_DIR="$HOME/.local/bin" UV_NO_MODIFY_PATH=1 sh "$installer"
  export PATH="$HOME/.local/bin:$PATH"
fi
cd "$ROOT"
uv sync --python 3.12
export ANSIBLE_CONFIG="$ROOT/ansible/ansible.cfg"
args=("$ROOT/ansible/playbook.yml")
if [[ -f "$ROOT/settings.local.yml" ]]; then
  args+=(-e "@$ROOT/settings.local.yml")
fi
exec uv run --no-sync ansible-playbook "${args[@]}" "$@"
