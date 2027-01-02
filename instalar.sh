#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Deja Horyzon listo para tu usuario, sin tocar el sistema (su entrada en la pantalla de ingreso la pone obtener.sh). No pisa archivos ajenos. Dice LISTO o ERROR.
# instalar.sh sacar: quita los enlaces y esa entrada, que pide la contraseña; tus ajustes en ~/.config/horyzon quedan.
aca=$(dirname "$(readlink -f "$0")"); conf=${XDG_CONFIG_HOME:-$HOME/.config}
enlazar() { # destino nombre
  if [ -e "$2" ] && [ ! -L "$2" ]; then echo "Ya existe $2 y no es de Horyzon"; echo ERROR; exit 1; fi
  mkdir -p "$(dirname "$2")" && ln -sfn "$1" "$2" || { echo ERROR; exit 1; }
}
if [ "$1" = sacar ]; then
  for f in ~/.local/bin/horyzon ~/.local/bin/horyzon-escritorio ~/.local/bin/horyzon-x11 ~/.local/bin/ptyxis "$conf/systemd/user/niri.service.d/horyzon.conf" "$conf/niri/config.kdl"; do
    case $(readlink "$f") in "$aca"/*) rm "$f" && echo "Quité $f" ;; esac
  done
  entrada=/usr/share/wayland-sessions/horyzon.desktop segundosClave=60
  if grep -qsx X-Horyzon=true "$entrada"; then # solo la nuestra
    trap : INT # cancelar esto no corta lo demás
    # El sudo que está esperando la contraseña no se puede cortar desde acá: antes se mira que haya alguien.
    if sudo -n rm -f "$entrada" 2> /dev/null || {
      echo "Para sacar «Horyzon» de la pantalla de ingreso hace falta tu contraseña. Apretá Enter para ponerla; en $segundosClave segundos sigo sin eso."
      { read -rt $segundosClave < /dev/tty; } 2> /dev/null && sudo rm -f "$entrada" < /dev/null
    }; then echo "Quité $entrada"
    else echo "Quedó «Horyzon» en la pantalla de ingreso; abre niri solo. Para sacarla: sudo rm $entrada"; fi
  fi
  echo LISTO; exit 0
fi
[ -x "$aca/bin/horyzon" ] || { echo "Primero corré construir.sh"; echo ERROR; exit 1; }
"$aca/revisar.sh" || { echo ERROR; exit 1; }
enlazar "$aca/bin/horyzon" ~/.local/bin/horyzon
enlazar "$aca/iniciar" ~/.local/bin/horyzon-escritorio
enlazar "$aca/parches/satelite" ~/.local/bin/horyzon-x11
command -v ptyxis >/dev/null || enlazar "$aca/datos/ptyxis" ~/.local/bin/ptyxis
# niri con los arreglos de Horyzon, solo para este usuario; /usr/bin/niri queda como está.
enlazar "$aca/.trabajo/niri.conf" "$conf/systemd/user/niri.service.d/horyzon.conf"
mkdir -p "$aca/.trabajo"; printf '[Service]\nExecStart=\nExecStart="%s" --session\n' "$aca/parches/niri-horyzon" > "$aca/.trabajo/niri.conf"
systemctl --user daemon-reload 2>/dev/null
mkdir -p "$conf/horyzon"
if [ ! -e "$conf/horyzon/pc.kdl" ]; then
  teclado=$(localectl status 2>/dev/null | awk -F': *' '/X11 Layout/{print $2}')
  printf '// Lo propio de esta PC: pantalla, teclado, cursor y atajos. Horyzon no lo vuelve a tocar.\ninput { keyboard { xkb { layout "%s"; }; }; }\n' "${teclado:-us}" > "$conf/horyzon/pc.kdl"
  # Con NVIDIA, los programas hechos con Chromium parpadean si niri no espera a que el cuadro esté terminado.
  [ -e /proc/driver/nvidia/version ] && echo 'debug { wait-for-frame-completion-before-queueing; }' >> "$conf/horyzon/pc.kdl"
fi
touch "$conf/horyzon/hyprland-pc.conf"
if [ -e "$conf/niri/config.kdl" ] && [ "$(readlink -f "$conf/niri/config.kdl")" != "$aca/niri/horyzon.kdl" ]; then
  echo "Ya tenés una configuración de niri; para usar Horyzon: ln -sfn $aca/niri/horyzon.kdl $conf/niri/config.kdl"
else enlazar "$aca/niri/horyzon.kdl" "$conf/niri/config.kdl"; fi
echo LISTO
