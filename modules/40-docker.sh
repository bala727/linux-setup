# shellcheck shell=bash
register_module docker "Docker Engine + Compose plugin from Docker's official repo"

install_docker() {
    if has docker; then
        ok "Docker already installed ($(docker --version))"
    else
        add_apt_repo docker "https://download.docker.com/linux/$OS_FAMILY/gpg" asc \
            "deb [arch=$ARCH signed-by=KEYRING] https://download.docker.com/linux/$OS_FAMILY $OS_CODENAME stable"
        apt_install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    fi

    if has_systemd; then
        run "${SUDO[@]}" systemctl enable --now docker
    fi

    if [[ $TARGET_USER != root ]] && ! id -nG "$TARGET_USER" | grep -qw docker; then
        run "${SUDO[@]}" usermod -aG docker "$TARGET_USER"
        [[ $DRY_RUN == true ]] || warn "Added $TARGET_USER to the 'docker' group — log out and back in to use docker without sudo."
    fi
}
