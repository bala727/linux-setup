#!/usr/bin/env bash
# linux-setup — set up a fresh Ubuntu/Debian machine for development in one command.
# https://github.com/bala727/linux-setup
set -Eeuo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/common.sh
. "$ROOT_DIR/lib/common.sh"

MODULES=()               # module names, in install order
declare -A MODULE_DESC   # name -> description

register_module() {
    MODULES+=("$1")
    MODULE_DESC[$1]=$2
}

for f in "$ROOT_DIR"/modules/*.sh; do
    # shellcheck source=/dev/null
    . "$f"
done

usage() {
    cat <<EOF
Usage: ${0##*/} [OPTIONS] [MODULE...]

Set up a fresh Ubuntu/Debian machine. With no modules and no --all, shows an
interactive menu to pick what to install.

Options:
  -a, --all       Install every module
  -n, --dry-run   Print what would be done without changing anything
  -l, --list      List available modules and exit
  -y, --yes       Don't ask for confirmation
  -h, --help      Show this help

Examples:
  ${0##*/}                       # pick modules from a menu
  ${0##*/} --all                 # install everything
  ${0##*/} base docker node      # install only these
  ${0##*/} --dry-run --all       # preview every command
EOF
}

list_modules() {
    printf '%sAvailable modules:%s\n' "$C_BOLD" "$C_RESET"
    for m in "${MODULES[@]}"; do
        printf '  %-12s %s\n' "$m" "${MODULE_DESC[$m]}"
    done
}

# Interactive selection: whiptail checklist when available, plain prompt otherwise.
choose_modules() {
    local -a picked=()
    if has whiptail && [[ -t 0 ]]; then
        local -a items=()
        for m in "${MODULES[@]}"; do items+=("$m" "${MODULE_DESC[$m]}" OFF); done
        local out
        out=$(whiptail --title "linux-setup" --separate-output \
              --checklist "Space to select, Enter to confirm:" 20 100 ${#MODULES[@]} \
              "${items[@]}" 3>&1 1>&2 2>&3) || die "Cancelled."
        mapfile -t picked <<<"$out"
    else
        list_modules
        local answer
        read -rp "Modules to install (space-separated, or 'all'): " answer
        if [[ $answer == all ]]; then picked=("${MODULES[@]}"); else read -ra picked <<<"$answer"; fi
    fi
    SELECTED=()
    for m in "${picked[@]}"; do [[ -n $m ]] && SELECTED+=("$m"); done
}

# In GitHub Actions, publish a module failure (with its last output lines) as an
# error annotation, so the cause shows on the run page without opening logs.
ci_annotate() {
    [[ ${GITHUB_ACTIONS:-} == true ]] || return 0
    local tail_txt
    tail_txt=$(tail -n 15 "$ci_log" | sed 's/\x1b\[[0-9;]*m//g')
    tail_txt=${tail_txt//'%'/'%25'}; tail_txt=${tail_txt//$'\r'/'%0D'}; tail_txt=${tail_txt//$'\n'/'%0A'}
    echo "::error title=Module '$1' failed (exit $2)::$tail_txt"
}

main() {
    local all=false assume_yes=false
    SELECTED=()
    while [[ $# -gt 0 ]]; do
        case $1 in
            -a|--all)     all=true ;;
            -n|--dry-run) DRY_RUN=true ;;
            -l|--list)    list_modules; exit 0 ;;
            -y|--yes)     assume_yes=true ;;
            -h|--help)    usage; exit 0 ;;
            -*)           usage >&2; die "Unknown option: $1" ;;
            *)            SELECTED+=("$1") ;;
        esac
        shift
    done

    if [[ $all == true ]]; then
        SELECTED=("${MODULES[@]}")
    elif [[ ${#SELECTED[@]} -eq 0 ]]; then
        choose_modules
    fi
    [[ ${#SELECTED[@]} -gt 0 ]] || die "No modules selected."

    for m in "${SELECTED[@]}"; do
        [[ -n ${MODULE_DESC[$m]:-} ]] || die "Unknown module '$m'. Run '${0##*/} --list' to see the options."
    done

    detect_os
    info "System: $OS_NAME ($OS_FAMILY/$OS_CODENAME, $ARCH)"
    info "User:   $TARGET_USER ($TARGET_HOME)"
    info "Modules: ${SELECTED[*]}"
    [[ $DRY_RUN == true ]] && warn "Dry run — nothing will be changed."

    if [[ $assume_yes != true && $DRY_RUN != true && -t 0 ]]; then
        read -rp "Continue? [Y/n] " reply
        [[ -z $reply || $reply =~ ^[Yy] ]] || die "Aborted."
    fi

    if [[ $DRY_RUN != true && $EUID -ne 0 ]]; then
        sudo -v || die "sudo access is required."
    fi

    title "Updating package index"
    apt_update
    # Modules download keys and installers with curl; make sure it exists first.
    if ! has curl || ! has gpg; then apt_install curl ca-certificates gnupg; fi

    local -a done_ok=() failed=()
    local ci_log; ci_log=$(mktemp)
    trap 'rm -f "$ci_log"' EXIT
    for m in "${SELECTED[@]}"; do
        title "$m — ${MODULE_DESC[$m]}"
        # Each module runs in a subshell with errexit, so one failure doesn't stop the rest.
        set +e
        if [[ ${GITHUB_ACTIONS:-} == true ]]; then
            ( set -e; "install_$m" ) 2>&1 | tee "$ci_log"
            local rc=${PIPESTATUS[0]}
        else
            ( set -e; "install_$m" )
            local rc=$?
        fi
        set -e
        if [[ $rc -eq 0 ]]; then
            done_ok+=("$m"); ok "$m done"
        else
            failed+=("$m"); error "$m failed (exit $rc)"
            ci_annotate "$m" "$rc"
        fi
    done

    title "Summary"
    local verb=Installed; [[ $DRY_RUN == true ]] && verb="Would install"
    [[ ${#done_ok[@]} -gt 0 ]] && ok "$verb: ${done_ok[*]}"
    if [[ ${#failed[@]} -gt 0 ]]; then
        error "Failed:    ${failed[*]}  — scroll up for the error, fix it, and re-run: ${0##*/} ${failed[*]}"
        exit 1
    fi
    info "All done. Open a new terminal so PATH and group changes take effect."
}

main "$@"
