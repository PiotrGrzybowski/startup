#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if [[ "${1:-}" == --update ]]; then
  shift
  set -- --tags packages,tools,shell,configs -e '{"startup_upgrade":true}' "$@"
fi
platform="$(uname -s)"
case "$platform" in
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
    if [[ "$platform" == Linux ]]; then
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
  rm -f "$installer"
  trap - EXIT
  export PATH="$HOME/.local/bin:$PATH"
fi
cd "$ROOT"
uv sync --python 3.12
export ANSIBLE_CONFIG="$ROOT/ansible/ansible.cfg"
args=("$ROOT/ansible/playbook.yml")
if [[ -f "$ROOT/settings.local.yml" ]]; then
  args+=(-e "@$ROOT/settings.local.yml")
fi

if [[ "$platform" != Darwin ]]; then
  exec uv run --no-sync ansible-playbook "${args[@]}" "$@"
fi

for arg in "$@"; do
  case "$arg" in
    --check|--list-*|--syntax-check|--version|--help|-h)
      exec uv run --no-sync ansible-playbook "${args[@]}" "$@" ;;
  esac
  if [[ "$arg" =~ ^-[CDKkv]*C[CDKkv]*$ ]]; then
    exec uv run --no-sync ansible-playbook "${args[@]}" "$@"
  fi
done

brew_path=/usr/local/bin/brew
if [[ "$(uname -m)" == arm64 ]]; then
  brew_path=/opt/homebrew/bin/brew
fi
if [[ "$brew_path" == /opt/homebrew/bin/brew && ! -x "$brew_path" ]]; then
  # Let Ansible resolve the package stage selection and run the installer from
  # this shell so its confirmation and sudo prompts have the terminal.
  tasks="$(ANSIBLE_NOCOLOR=1 uv run --no-sync ansible-playbook "${args[@]}" "$@" --list-tasks)"
  if [[ "$tasks" == *'Locate Homebrew'* ]]; then
    if ! xcode-select -p >/dev/null 2>&1; then
      echo "Run xcode-select --install, finish installation, then rerun bootstrap." >&2
      exit 1
    fi
    brew_installer="$(/usr/bin/curl --fail --location --silent --show-error --retry 3 \
      https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    /bin/bash -c "$brew_installer"
  fi
fi

# Homebrew package installers that prompt for sudo must run in the foreground.
terminal_cask_file="$(mktemp)"
trap 'rm -f "$terminal_cask_file"' EXIT
uv run --no-sync ansible-playbook "${args[@]}" "$@" -e "startup_terminal_cask_file=$terminal_cask_file"
if [[ -s "$terminal_cask_file" ]]; then
  terminal_casks=()
  while IFS= read -r cask; do
    terminal_casks+=("$cask")
  done < "$terminal_cask_file"
  "$brew_path" install --cask "${terminal_casks[@]}"
fi
