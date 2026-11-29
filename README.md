# startup

Personal workstation setup for macOS and Ubuntu, on ARM64 and x86-64.
Ansible configures the local machine; mise manages development tool versions.

## Before running

Review `settings.yml`, `mise.toml`, and `configs/`. The Neovim file is a starter
config. The shared tmux and Zsh configs are based on the existing setup.
Config files are copied, not linked. Changed originals get timestamped backups beside
those files. Changes made directly to managed files will be replaced on the next run.

Run as your regular user. Ubuntu package installation needs sudo. On macOS, use
`xcode-select -p` to check for active developer tools. If that fails, run
`xcode-select --install`, finish Apple's installation dialog, then run bootstrap.
An active full Xcode installation also satisfies the playbook's check. On a fresh
Mac, install the developer tools before cloning if Apple's Git prompts for them.

On Apple Silicon, the `packages` stage runs the official Homebrew installer if
Homebrew is missing. Run from a terminal so you can confirm the installation and
enter your administrator password if prompted. On Intel Macs, the package stage
requires an existing Homebrew at `/usr/local/bin/brew` because the
[current Homebrew installer](https://docs.brew.sh/Installation) requires Apple Silicon.

## Run

```sh
./bootstrap.sh --list-tasks
./bootstrap.sh --check --diff
./bootstrap.sh --ask-become-pass  # Ubuntu, when sudo requires a password
./bootstrap.sh                    # macOS, or Ubuntu with passwordless sudo
```

Bootstrap installs uv 0.9.5 only if uv is missing, then uses uv to prepare Python
3.12 and a project-local Ansible environment. Ansible is pinned in `pyproject.toml`;
transitive Python dependencies are not locked yet. Existing uv installations are reused.
Bootstrap preparation can download/install dependencies even with `--check` or
`--list-tasks`. Both flags skip Homebrew installation. A dry run on a Mac
without Homebrew skips the formula and cask checks.

Shell examples:

```sh
./bootstrap.sh --tags packages
./bootstrap.sh --tags packages,tools
./bootstrap.sh --tags packages,shell,configs
./bootstrap.sh --tags tools
./bootstrap.sh --tags configs --check --diff
./bootstrap.sh --tags configs
./bootstrap.sh --tags repos
./bootstrap.sh --tags verify
```

Run packages before tools on a new machine. `tools` installs the global mise
manifest and activates mise in `.bashrc` and `.zshrc`. Open a new interactive shell
after setup. Bash login shells must source `.bashrc` from their existing profile.
The macOS mise version follows Homebrew; Linux uses the release in `settings.yml`.
`mise.toml` uses version tracks for most runtimes; exact versions can be substituted.
Node supplies npm and npx. Rust supplies rustc and cargo. uv provides Python tooling.

Dry runs are advisory: package command tasks may be skipped and tool installation
and verification are skipped. Initial dry runs can fail if a prerequisite directory
or package would only be created during a real run. No full rollback is provided.

## Customize

Edit tracked settings for defaults shared by all your machines. Put machine-specific
values into `settings.local.yml` (gitignored); it overrides the defaults:

```yaml
startup_linux_desktop: true
startup_repos:
  - url: https://github.com/your-account/your-project.git
    dest: "{{ startup_home }}/src/your-project"
    version: main
```

Existing repositories are left untouched (`update: false`, `force: false`). Configure
SSH credentials separately before cloning private repositories. No credentials belong
in this public repo. Set `startup_configs: []` to leave application configs alone.
On macOS, the `tools` stage uses the installed Rust toolchain to build the
pinned Alacritty release into `~/Applications` when the app is missing. The
Homebrew Alacritty cask is disabled. Set `startup_install_alacritty: false` to
skip the macOS build. Linux desktop installation remains opt-in through APT.
When the Alacritty config is selected, the `configs` stage downloads the pinned
Tokyo Night palette from [alacritty-theme](https://github.com/alacritty/alacritty-theme),
checks its SHA-256, and places it next to `alacritty.toml`. Dry runs skip the download.

The shared tmux config uses `Ctrl-f` as the prefix and installs pinned checkouts
of TPM and tmux-resurrect. Copy mode uses `pbcopy` on macOS and `xclip` when
available on Linux.

### Development tools and apps on macOS

The package stage installs GitHub CLI, ripgrep, fd, jq, just, Ruff, AWS CLI,
Azure CLI, Docker Desktop, Karabiner-Elements, ChatGPT desktop (including Codex),
Codex CLI, Claude Desktop, and Claude Code through Homebrew. Existing copies
of those desktop apps in their standard locations and existing Codex or Claude
CLIs in `~/.local/bin` keep their installation and update channel. Sign in
separately on each Mac.

The `configs` stage installs the shared Karabiner profile at
`~/.config/karabiner/karabiner.json` on macOS and backs up the previous file if
it differs. Run bootstrap from a terminal so the Docker Desktop and Karabiner
installers can request an administrator password. Open Docker Desktop to complete
first-run setup and open Karabiner-Elements to grant the macOS permissions it
requests.

### Zsh

The package stage installs Zsh and Pygments. The `shell` stage installs Oh My Zsh
and its custom plugins. The `configs` stage applies `configs/zsh/zshrc`, including
the `robbyrussell` theme, autosuggestions, vi mode, syntax highlighting, and
Neovim as the editor. To try this setup without changing your other app configs:

```sh
./bootstrap.sh --tags packages,shell,configs -e '{"startup_configs":[{"src":"configs/zsh/zshrc","dest":".zshrc"}]}'
exec zsh -l
```

Put per-device paths, aliases, and environment settings in `~/.zshrc.local`.
The shared config sources it before Oh My Zsh. The previous `.zshrc` is backed up
beside the installed file. Machine-specific Python, JDK, Maven, and compiler
paths can go in the local file. The login shell is selected by the operating
system or user account.

## Update an existing device

Pull the shared repository changes on each device, then preview and apply them:

```sh
git pull --ff-only
./bootstrap.sh --update --check --diff
./bootstrap.sh --update
```

`--update` upgrades the declared Homebrew formulae, casks, or APT packages,
fast-forwards Oh My Zsh and its plugins, and reapplies the runtime manifest and
app configs with backups. Homebrew applies its usual cask upgrade rules.
The preview shows config diffs and never runs Homebrew upgrades or Git pulls.
Use `--skip-tags configs` to update packages and shell plugins while skipping
the app config copies. Ordinary bootstrap runs install missing packages and
plugins without requesting upgrades.

## Validate on the target host

```sh
bash -n bootstrap.sh
./bootstrap.sh --syntax-check
./bootstrap.sh --check --diff
# Apply a reviewed stage, then verify:
./bootstrap.sh --tags tools
./bootstrap.sh --tags verify
# Run again and inspect the recap for unexpected changes:
./bootstrap.sh
```

Verification executes each managed runtime, npm, npx, cargo, and uv through mise.
A successful rerun should report no changes once the declared versions are installed.
Host testing does not prove fresh-device bootstrap coverage. VMs and CI are optional.

Keep `settings.local.yml` and per-device shell configuration out of the shared repo.
