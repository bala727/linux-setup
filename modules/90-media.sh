# shellcheck shell=bash
register_module media "Media & desktop helpers: ffmpeg, ImageMagick, yad, zenity, xclip"

install_media() {
    apt_install ffmpeg imagemagick yad zenity xclip libnotify-bin
}
