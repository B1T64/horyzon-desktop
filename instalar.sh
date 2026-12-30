#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Deja tero listo para tu usuario, sin tocar el sistema. No pisa archivos ajenos. Dice LISTO o ERROR.
# instalar.sh sacar: quita los enlaces; tus ajustes en ~/.config/tero quedan.
aca=$(dirname "$(readlink -f "$0")"); conf=${XDG_CONFIG_HOME:-$HOME/.config}
enlazar() { # destino nombre
  if [ -e "$2" ] && [ ! -L "$2" ]; then echo "Ya existe $2 y no es de tero"; echo ERROR; exit 1; fi
  mkdir -p "$(dirname "$2")" && ln -sfn "$1" "$2" || { echo ERROR; exit 1; }
}
if [ "$1" = sacar ]; then
  for f in ~/.local/bin/tero ~/.local/bin/tero-escritorio "$conf/niri/config.kdl"; do
    case $(readlink "$f") in "$aca"/*) rm "$f" && echo "Quité $f" ;; esac
  done
  echo LISTO; exit 0
fi
[ -x "$aca/bin/tero" ] || { echo "Primero corré construir.sh"; echo ERROR; exit 1; }
enlazar "$aca/bin/tero" ~/.local/bin/tero
enlazar "$aca/iniciar" ~/.local/bin/tero-escritorio
mkdir -p "$conf/tero"
if [ ! -e "$conf/tero/pc.kdl" ]; then
  teclado=$(localectl status 2>/dev/null | awk -F': *' '/X11 Layout/{print $2}')
  printf '// Lo propio de esta PC: pantalla, teclado, cursor y atajos. tero no lo vuelve a tocar.\ninput { keyboard { xkb { layout "%s"; }; }; }\n' "${teclado:-us}" > "$conf/tero/pc.kdl"
fi
touch "$conf/tero/hyprland-pc.conf"
if [ -e "$conf/niri/config.kdl" ] && [ "$(readlink -f "$conf/niri/config.kdl")" != "$aca/niri/tero.kdl" ]; then
  echo "Ya tenés una configuración de niri; para usar tero: ln -sfn $aca/niri/tero.kdl $conf/niri/config.kdl"
else enlazar "$aca/niri/tero.kdl" "$conf/niri/config.kdl"; fi
command -v quickshell >/dev/null || [ -x "$aca/.trabajo/quickshell/usr/bin/quickshell" ] || echo "Falta instalar Quickshell"
echo LISTO
