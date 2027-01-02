# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"; python3 -c "import json; f='$T/ajustes.json'; a=json.load(open(f)); a['bloquearMinutos']=5; a['dockSiempre']=True; json.dump(a,open(f,'w'))"; export HORYZON_INTERFAZ=$T/rapida/interfaz; rm -rf "$T/rapida"; mkdir -p "$T/rapida"; cp -r interfaz "$T/rapida/"; for d in fondo datos bin; do ln -sfn "$PWD/$d" "$T/rapida/$d"; done; sed -i 's/inutos \* 60/inutos/; s/modelData \* 60/modelData/' "$T/rapida/interfaz/seguridad/Bloqueo.qml"
# Un juego a pantalla completa en Wayland.
. pruebas/encerrado.sh || exit 1
modo=wayland; . pruebas/juego.sh
