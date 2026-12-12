# shellcheck shell=bash
register_module python "Python 3 with pip, venv and pipx"

install_python() {
    apt_install python3 python3-pip python3-venv pipx
    as_user pipx ensurepath
}
