# shellcheck shell=bash
register_module kubernetes "kubectl (latest stable) and Helm"

install_kubernetes() {
    if has kubectl; then
        ok "kubectl already installed"
    else
        local version minor
        version=$(curl -fsSL https://dl.k8s.io/release/stable.txt) || die "Could not look up the latest Kubernetes version."
        minor=${version%.*}            # v1.37.4 -> v1.37
        info "Using Kubernetes package repo $minor"
        add_apt_repo kubernetes "https://pkgs.k8s.io/core:/stable:/$minor/deb/Release.key" asc \
            "deb [signed-by=KEYRING] https://pkgs.k8s.io/core:/stable:/$minor/deb/ /"
        apt_install kubectl
    fi

    if has helm; then
        ok "Helm already installed"
    else
        info "Installing Helm with the official installer"
        has openssl || apt_install openssl     # used by the installer to verify the download
        if [[ $DRY_RUN == true ]]; then
            run "curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash"
        else
            curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
        fi
    fi
}
