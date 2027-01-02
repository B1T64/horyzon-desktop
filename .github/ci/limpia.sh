#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# En un sistema recién creado: el comando de instalación tal cual, abrir el escritorio (salvo con SOLO_INSTALAR), repetir el comando y sacarlo. Como root.
set -euo pipefail
[ -e /.dockerenv ] || { echo "limpia.sh es solo para el contenedor de la CI"; exit 1; }
repo=$(readlink -f "$(dirname "$0")/../..")
case $(. /etc/os-release; echo "$ID") in
  arch) trabada=locked; programas() { pacman -Syu --needed --noconfirm "$@"; }; prueba="sway foot wtype grim bubblewrap dbus python procps-ng glib2" ;;
  *) programas() { apt-get update -q; DEBIAN_FRONTEND=noninteractive apt-get install -yq "$@"; }; prueba="sway foot wtype grim bubblewrap dbus-daemon python3 procps libglib2.0-bin" ;;
esac
programas sudo
useradd -m -s /bin/bash persona; echo 'persona ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/persona
# El repo es de otro usuario. En un archivo y no en GIT_CONFIG_*: el git de 24.04 no le pasa esas variables a la otra punta.
printf '[safe]\n\tdirectory = *\n' >> /etc/gitconfig
como() { runuser -u persona -- env HOME=/home/persona HORYZON_ORIGEN="$repo" HORYZON_VERSION=HEAD LIBGL_ALWAYS_SOFTWARE=1 HORYZON_LENTO="${HORYZON_LENTO:-2}" "$@"; }
# Como en una PC usada, que ya tiene programas de snap y de flatpak en el menú: una prueba que no los esperaba cortaba la instalación.
# Se llama igual que uno de los de mentira de las pruebas, para que moleste.
for d in /var/lib/snapd/desktop/applications /var/lib/flatpak/exports/share/applications; do
  install -d "$d"; printf '[Desktop Entry]\nType=Application\nName=Uno\nExec=true\n' > "$d/ya-estaba.desktop"
done
# HORYZON_VERSION=HEAD: se prueba lo que trae este cambio, no la última versión publicada.
# Por la entrada, igual que con curl: así se nota si algo se come el resto del guion.
como bash < "$repo/obtener.sh" | tee /dev/stderr | tail -1 | grep -qx LISTO
d=/home/persona/.local/share/horyzon-desktop
if [ -z "${SOLO_INSTALAR:-}" ]; then
  # Recién ahora lo que usa la prueba: si a la lista de paquetes le falta algo, tiene que fallar.
  # shellcheck disable=SC2086 # cada palabra es un paquete
  programas $prueba
  install -d -m 1777 /tmp/.X11-unix; install -d -m 700 -o persona -g persona "/run/user/$(id -u persona)"
  como bash "$d/pruebas/probar.sh" pruebas/guiones/instalado.sh | tee /tmp/salida.txt
  mkdir -p "$repo/fotos-limpia"; cp "$d"/.trabajo/prueba/instalado/{*.png,interfaz.log} "$repo/fotos-limpia/"
  grep -q 'motor de ventanas si, interfaz si' /tmp/salida.txt
  if grep -E 'is not installed|^MAL' /tmp/salida.txt; then exit 1; fi
fi
echo "== la entrada en la pantalla de ingreso"; entrada=/usr/share/wayland-sessions/horyzon.desktop
[ "$(stat -c '%U %a' $entrada)" = "root 644" ]; cmp $entrada "$d/datos/horyzon.desktop"
# El control no conoce DesktopNames, que es de las pantallas de ingreso: la de niri también la lleva.
[ -z "$(desktop-file-validate $entrada | grep -v '"DesktopNames"')" ]; command -v "$(sed -n 's/^Exec=//p' $entrada)"
echo "== la contraseña, con las reglas de este sistema"
echo persona:prueba | chpasswd; u=$(id -u persona); install -d -m 700 -o persona -g persona "/run/user/$u"
# Los errores se cuentan acá. Sin systemd no está: se deja como queda después de entrar por primera vez.
install -d /run/faillock; install -m 600 -o persona /dev/null /run/faillock/persona
# En base 24.04 Quickshell no está en el sistema: es el que compiló la instalación.
claves() { como env PATH="$PATH:$d/.trabajo/quickshell/usr/bin" XDG_RUNTIME_DIR="/run/user/$u" QT_QPA_PLATFORM=offscreen HORYZON_CLAVES="$1" timeout 120 quickshell --no-color -p "$d/pruebas/contrasena.qml" 2>&1 | tee /tmp/claves.txt; }
claves "mala prueba"; grep -q 'mala: no entra' /tmp/claves.txt; grep -q 'prueba: entra' /tmp/claves.txt
# Donde los errores traban la cuenta, la pantalla bloqueada lo tiene que poder decir.
[ -z "${trabada:-}" ] || { claves "mala mala mala prueba"; grep -q "prueba: no entra .*$trabada" /tmp/claves.txt; }
echo "== otra vez, para actualizar"; como bash < "$repo/obtener.sh" | tail -1 | grep -qx LISTO
echo "== sacar"; como "$d/instalar.sh" sacar; [ ! -e /home/persona/.local/bin/horyzon-escritorio ]
[ ! -e $entrada ]; [ -e "${entrada%/*}/niri.desktop" ]
echo LISTO
