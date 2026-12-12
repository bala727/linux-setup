# shellcheck shell=bash
register_module vscode "Visual Studio Code from Microsoft's repo (desktop only)"

install_vscode() {
    if has code; then
        ok "VS Code already installed"
        return
    fi
    case $ARCH in
        amd64|arm64|armhf) ;;
        *) die "VS Code packages are not available for architecture '$ARCH'." ;;
    esac
    add_apt_repo vscode https://packages.microsoft.com/keys/microsoft.asc asc \
        "deb [arch=$ARCH signed-by=KEYRING] https://packages.microsoft.com/repos/code stable main"
    apt_install code
}
