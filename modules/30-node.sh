# shellcheck shell=bash
register_module node "Node.js LTS via nvm (per-user, no sudo needed for npm -g)"

NVM_VERSION=${NVM_VERSION:-v0.41.0}

install_node() {
    local nvm_dir="$TARGET_HOME/.nvm"
    if [[ -s $nvm_dir/nvm.sh ]]; then
        ok "nvm already installed in $nvm_dir"
    else
        info "Installing nvm $NVM_VERSION"
        as_user bash -c "curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_VERSION/install.sh | bash"
    fi
    info "Installing the latest Node.js LTS"
    # shellcheck disable=SC2016  # expanded by the inner shell
    as_user bash -c 'source "$1/nvm.sh" && nvm install --lts && nvm alias default "lts/*"' _ "$nvm_dir"
}
