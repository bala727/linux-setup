# shellcheck shell=bash
register_module base "Essential CLI tools: git, curl, build-essential, vim, tmux, htop, jq, tree, zip…"

install_base() {
    local pkgs=(
        ca-certificates curl wget gnupg git build-essential
        vim tmux htop tree jq unzip zip rsync
        bash-completion net-tools openssh-client
    )
    apt_install "${pkgs[@]}"
}
