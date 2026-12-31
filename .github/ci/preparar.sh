#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Prepara un contenedor ubuntu:26.04 para correr los escenarios. Como root. NO es para una PC de verdad.
#   preparar.sh [brave]
set -euo pipefail
[ -e /.dockerenv ] || { echo "preparar.sh es solo para el contenedor de la CI"; exit 1; }
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -yq software-properties-common ca-certificates curl
add-apt-repository -y ppa:duxlabs/dux-repo
apt-get update -q
apt-get install -yq build-essential cmake ninja-build git pkg-config libwayland-dev wayland-protocols libwayland-bin \
  sway foot wtype grim niri quickshell xwayland-satellite xwayland hyprland \
  dbus dbus-daemon bubblewrap pipewire pipewire-bin pipewire-pulse wireplumber \
  libgl1-mesa-dri libegl-mesa0 libgbm1 mesa-vulkan-drivers \
  qml6-module-qt5compat-graphicaleffects qml6-module-qtquick qml6-module-qtquick-layouts qt6-wayland libqt6svg6 \
  tesseract-ocr tesseract-ocr-spa tesseract-ocr-eng libtesseract5 libzbar0t64 \
  wf-recorder ffmpeg xdg-user-dirs xdg-utils x11-utils libx11-6 libglib2.0-bin procps psmisc util-linux \
  python3 python3-pil python3-gi python3-dbus gir1.2-glib-2.0 \
  nautilus fonts-ubuntu yaru-theme-icon adwaita-icon-theme ubuntu-wallpapers-resolute

if [ "${1:-}" = brave ]; then
  curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
  curl -fsSLo /etc/apt/sources.list.d/brave-browser-release.sources https://brave-browser-apt-release.s3.brave.com/brave-browser.sources
  apt-get update -q
  apt-get install -yq brave-browser
fi

# Los guiones esperan tener estos programas en el menú. Alcanza con la ficha: probar.sh les cambia el Exec por una terminal vacía.
while IFS='|' read -r id nombre icono categorias; do
  f=/usr/share/applications/$id.desktop
  [ -e "$f" ] || printf '[Desktop Entry]\nType=Application\nName=%s\nExec=foot\nIcon=%s\nStartupWMClass=%s\nCategories=%s\n' "$nombre" "$icono" "$id" "$categorias" > "$f"
done <<'F'
brave-browser|Brave|brave-browser|Network;WebBrowser;
org.gnome.Nautilus|Archivos|org.gnome.Nautilus|Utility;Core;FileManager;
org.gnome.Ptyxis|Terminal|org.gnome.Ptyxis|System;TerminalEmulator;
com.anthropic.Claude|Claude|utilities-terminal|Utility;Development;
steam|Steam|steam|Network;FileTransfer;Game;
org.vinegarhq.Sober|Sober|applications-games|GTK;Game;
com.modrinth.ModrinthApp|Modrinth App|applications-games|Game;
com.discordapp.Discord|Discord|discord|Network;InstantMessaging;
spotify|Spotify|spotify|Audio;Music;Player;AudioVideo;
code|Visual Studio Code|text-editor|TextEditor;Development;IDE;
org.gnome.Calculator|Calculadora|accessories-calculator|Utility;
org.gnome.TextEditor|Editor de texto|text-editor|Utility;TextEditor;
org.gnome.Characters|Caracteres|accessories-character-map|Utility;
tuxblox-roblox-studio|Roblox Studio|applications-games|Development;
F

# Acá niri corre sin /tmp/.X11-unix de nadie: hay que crearla para que los programas X11 (Brave) abran.
install -d -m 1777 /tmp/.X11-unix
# bwrap y los guiones van con un usuario común.
id prueba >/dev/null 2>&1 || useradd -m -s /bin/bash prueba
install -d -m 700 -o prueba -g prueba "/run/user/$(id -u prueba)"
