# linux-setup

[![CI](https://github.com/bala727/linux-setup/actions/workflows/ci.yml/badge.svg)](https://github.com/bala727/linux-setup/actions/workflows/ci.yml)
![Bash](https://img.shields.io/badge/Bash-121011?logo=gnu-bash&logoColor=white)
![Ubuntu | Debian](https://img.shields.io/badge/Ubuntu%20%7C%20Debian-E95420?logo=ubuntu&logoColor=white)

Set up a fresh **Ubuntu / Debian** machine for development in one command:
Docker, Kubernetes tools, Node.js, Python, Google Cloud CLI, GitHub CLI, VS Code and more.

- **Pick what you need** from a menu, or pass module names / `--all`
- **Safe to re-run**: anything already installed is skipped
- **Preview first** with `--dry-run`
- **Uses official sources**: vendor apt repos with signed keys, not random binaries
- **Keeps going**: if one module fails, the rest still install, and a summary tells you what to re-run
- Tested in CI on Ubuntu 22.04, Ubuntu 24.04 and Debian 12

## Quick start

```bash
git clone https://github.com/bala727/linux-setup.git
cd linux-setup
./setup.sh
```

A checklist appears: press **Space** to select modules, **Enter** to install.

## Usage

```bash
./setup.sh                      # pick modules from a menu
./setup.sh --all                # install everything
./setup.sh base docker node     # install only these
./setup.sh --dry-run --all      # show every command without changing anything
./setup.sh --list               # list modules
./setup.sh --yes docker         # no confirmation prompt (for scripts/CI)
```

Run it as your normal user: it calls `sudo` when needed and installs per-user tools
(nvm, pipx paths, docker group) for **you**, not root.

## Modules

| Module | Installs | Source |
|---|---|---|
| `base` | git, curl, wget, build-essential, vim, tmux, htop, tree, jq, zip/unzip, rsync, bash-completion, net-tools | distro apt |
| `python` | python3, pip, venv, pipx | distro apt |
| `node` | nvm + latest Node.js LTS (set as default) | [nvm](https://github.com/nvm-sh/nvm) |
| `docker` | Docker Engine, Buildx, Compose plugin; enables the service; adds you to the `docker` group | [download.docker.com](https://docs.docker.com/engine/install/) |
| `kubernetes` | kubectl (latest stable minor), Helm | [pkgs.k8s.io](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/), [helm.sh](https://helm.sh/docs/intro/install/) |
| `gcloud` | Google Cloud CLI (gcloud, gsutil, bq) | [packages.cloud.google.com](https://cloud.google.com/sdk/docs/install#deb) |
| `gh` | GitHub CLI | [cli.github.com](https://github.com/cli/cli/blob/trunk/docs/install_linux.md) |
| `vscode` | Visual Studio Code | [packages.microsoft.com](https://code.visualstudio.com/docs/setup/linux) |
| `media` | ffmpeg, ImageMagick, yad, zenity, xclip, libnotify | distro apt |

## After installing

- **Log out and back in** (or reboot) so the `docker` group and PATH changes apply.
- `gh auth login && gh auth setup-git`: connect git to GitHub.
- `gcloud init`: log in to Google Cloud.
- `node --version`: open a new terminal first so nvm is loaded.

## Configuration

| Variable | Default | Purpose |
|---|---|---|
| `NVM_VERSION` | `v0.41.0` | nvm release to install |

```bash
NVM_VERSION=v0.41.0 ./setup.sh node
```

## Adding your own module

Create `modules/NN-name.sh` (NN sets the order):

```bash
# shellcheck shell=bash
register_module mytool "One-line description shown in the menu"

install_mytool() {
    if has mytool; then ok "mytool already installed"; return; fi
    apt_install mytool
}
```

Helpers from [`lib/common.sh`](lib/common.sh): `run` (respects `--dry-run`), `apt_install`,
`add_apt_repo`, `has`, `as_user`, `info` / `ok` / `warn` / `die`, and the variables
`OS_FAMILY`, `OS_CODENAME`, `ARCH`, `TARGET_USER`, `TARGET_HOME`.

## Project layout

```
setup.sh            entry point: argument parsing, menu, runs modules, summary
lib/common.sh       logging, dry-run, apt and repo helpers, OS detection
modules/*.sh        one file per module
.github/workflows/  ShellCheck + real installs on Ubuntu and Debian
```

## License

[MIT](LICENSE)
