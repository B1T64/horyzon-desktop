# SPDX-License-Identifier: GPL-3.0-only
# antes: python3 -c "import json; f='$T/ajustes.json'; a=json.load(open(f)); a['bloquearMinutos']=4; json.dump(a,open(f,'w'))"; export HORYZON_INTERFAZ=$T/rapida/interfaz; rm -rf "$T/rapida"; mkdir -p "$T/rapida"; cp -r interfaz "$T/rapida/"; for d in fondo datos bin; do ln -sfn "$PWD/$d" "$T/rapida/$d"; done; sed -i 's/inutos \* 60/inutos/; s/modelData \* 60/modelData/' "$T/rapida/interfaz/seguridad/Bloqueo.qml"
# La pantalla se bloquea sola también cuando se eligió otro tiempo que los 5 minutos de fábrica. Acá los minutos se cuentan como segundos.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
for i in $(seq 40); do [ -e "$R/horyzon-bloqueado-$N" ] && break; sleep .25; done
if [ -e "$R/horyzon-bloqueado-$N" ]; then echo "bien  se bloqueó sola con otro tiempo elegido"; else echo "MAL   con otro tiempo elegido no se bloquea nunca"; FALLAS=$((FALLAS+1)); fi
echo "fallas: $FALLAS"
