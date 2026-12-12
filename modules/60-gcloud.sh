# shellcheck shell=bash
register_module gcloud "Google Cloud CLI (gcloud, gsutil, bq)"

install_gcloud() {
    if has gcloud; then
        ok "Google Cloud CLI already installed"
        return
    fi
    add_apt_repo google-cloud-sdk https://packages.cloud.google.com/apt/doc/apt-key.gpg asc \
        "deb [signed-by=KEYRING] https://packages.cloud.google.com/apt cloud-sdk main"
    apt_install google-cloud-cli
    info "Run 'gcloud init' to log in and pick a project."
}
