# startup

Personal workstation setup for macOS and Ubuntu, on ARM64 and x86-64.
Ansible configures the local machine; mise manages development tool versions.

## Before running

Review `settings.yml`, `mise.toml`, and `configs/`. The included tmux, Neovim,
and Alacritty configs are minimal starting points, not imports of your current setup.
Config files are copied, not linked. Changed originals get timestamped backups beside
those files. Changes made directly to managed files will be replaced on the next run.

Run as your regular user. Ubuntu package installation needs sudo. On macOS,
install Command Line Tools (`xcode-select --install`) and Homebrew (https://brew.sh)
first. The playbook checks for both and stops with instructions if they are missing.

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
`--list-tasks`; those flags apply to the playbook, not bootstrap preparation.

Shell examples:

```sh
./bootstrap.sh --tags packages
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
Alacritty is installed on macOS; Linux desktop installation is opt-in.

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

## GitHub

The project is ready to publish, but no remote repository has been created yet.
Before publishing, review all tracked files for personal data and keep
`settings.local.yml` untracked.
