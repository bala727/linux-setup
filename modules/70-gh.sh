# shellcheck shell=bash
register_module gh "GitHub CLI (gh)"

install_gh() {
    if has gh; then
        ok "GitHub CLI already installed"
    else
        add_apt_repo github-cli https://cli.github.com/packages/githubcli-archive-keyring.gpg gpg \
            "deb [arch=$ARCH signed-by=KEYRING] https://cli.github.com/packages stable main"
        apt_install gh
    fi
    info "Run 'gh auth login' and then 'gh auth setup-git' to connect git to your account."
}
