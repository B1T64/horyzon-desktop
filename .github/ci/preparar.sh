#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Prepara un contenedor ubuntu:26.04 para correr los escenarios y compila Horyzon mientras tanto. Como root. NO es para una PC de verdad.
# shellcheck disable=SC2086 # las listas van sin comillas a propósito: cada palabra es un paquete
set -euo pipefail
[ -e /.dockerenv ] || { echo "preparar.sh es solo para el contenedor de la CI"; exit 1; }
cd "$(dirname "$(readlink -f "$0")")/../.."
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
# Primero, y entero, lo que se usa para compilar y para las pruebas del motor (Mesa dibuja el fondo con el procesador).
apt-get install -yq ca-certificates build-essential cmake ninja-build git pkg-config \
  libwayland-dev libwayland-bin wayland-protocols libegl1 libgles2 libgl1-mesa-dri locales
locale-gen es_ES.UTF-8 # la prueba del buscador mira los nombres en español
install -m644 datos/duxlabs-ubuntu-dux-repo-resolute.sources /etc/apt/sources.list.d/
apt-get update -q
paquetes="$(grep -v '^#' datos/paquetes.txt | xargs) sway foot wtype grim xwayland hyprland \
  dbus dbus-daemon bubblewrap pipewire pipewire-pulse wireplumber \
  libegl-mesa0 libgbm1 mesa-vulkan-drivers \
  ffmpeg x11-utils libx11-6 libglib2.0-bin procps psmisc util-linux \
  lua5.4 python3 python3-pil python3-gi python3-dbus gir1.2-glib-2.0 gir1.2-gtk-4.0 \
  yaru-theme-icon adwaita-icon-theme ubuntu-wallpapers-resolute"
# El - final es "este no": los recomendados arrastran un GNOME entero, con su entrada, sus redes y su ayuda, que acá no se abre. Son 280 paquetes de 1250.
paquetes+=" gnome-shell- gdm3- ubuntu-session- gnome-control-center- gnome-remote-desktop- evolution-data-server- network-manager- modemmanager- fwupd- ibus- yelp- papers-"
# Lo que ya está y apt cambiaría por una versión más nueva (libc, por ejemplo) también va antes: mientras se compila, solo se agregan paquetes.
viejos=$(apt-get install -s $paquetes | awk '$1 == "Inst" && $3 ~ /^\[/ {print $2}')
[ -z "$viejos" ] || apt-get install -yq $viejos

# bwrap, los guiones y el compilador van con un usuario común.
id prueba >/dev/null 2>&1 || useradd -m -s /bin/bash prueba
install -d -m 700 -o prueba -g prueba "/run/user/$(id -u prueba)"
chown -R prueba: .
echo "== a los $SECONDS s: compila Horyzon y se instala lo de las pruebas, a la vez"
dicho=$(mktemp); runuser -u prueba -- env HOME=/home/prueba ./construir.sh > "$dicho" 2>&1 & compila=$!
apt-get install -yq $paquetes & instala=$!
i=0; wait $instala || i=$?; echo "== a los $SECONDS s: terminó de instalar, código $i"
c=0; wait $compila || c=$?; echo "== a los $SECONDS s: terminó de compilar, código $c"; cat "$dicho"
[ $i = 0 ] || echo "ERROR: falló instalar los paquetes de las pruebas (código $i)"
[ $c = 0 ] || echo "ERROR: falló compilar Horyzon (código $c)"
[ $i$c = 00 ]

# Si a la interfaz le falta un módulo de Qt no arranca y fallan todos los escenarios: mejor saberlo ya, y con el nombre.
falta=0
for m in $(grep -rhoE '^import Qt[A-Za-z0-9.]*' interfaz --include=*.qml | cut -d' ' -f2 | sort -u); do
  compgen -G "/usr/lib/*/qt6/qml/${m//.//}/qmldir" > /dev/null || { echo "ERROR: falta el módulo de Qt $m"; falta=1; }
done
[ "$falta" = 0 ]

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

# Sin /tmp/.X11-unix niri apaga los programas X11.
install -d -m 1777 /tmp/.X11-unix
