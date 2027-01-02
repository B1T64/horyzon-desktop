# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"; rm -rf "$T/rapida"; mkdir -p "$T/rapida"; cp -r interfaz "$T/rapida/"; for d in fondo datos bin; do ln -sfn "$PWD/$d" "$T/rapida/$d"; done; sed -i 's/msQueda: 6000/msQueda: 2500/' "$T/rapida/interfaz/pantalla/Salida.qml"; export HORYZON_INTERFAZ=$T/rapida/interfaz
# La primera vez en pantalla completa se dice cómo salir; después, nunca más. Y la tecla que dice tiene que servir.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
capa() { niri msg -j layers | grep -c "horyzon-salida"; }
hasta() { local d; for i in $(seq 40); do d=$($2); [ "$d" = "$3" ] && break; sleep .15; done; if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: $d (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
anotada() { python3 -c "import json; print(json.load(open('$T/config/horyzon/ajustes.json')).get('sabeSalir'))" 2>/dev/null || echo None; }
alto() { niri msg -j windows | python3 -c "import json,sys; print(next(w['layout']['window_size'][1] for w in json.load(sys.stdin) if w['is_focused']))"; }
ventana a A; sleep 1; hasta "en una ventana común no aparece" capa 0
super -M shift -k f -m shift; hasta "entra en pantalla completa" alto 1080; hasta "y dice cómo salir" capa 1; sleep .4; foto 1-aviso
super -M shift -k f -m shift; hasta "sale antes de poder leerlo: se va" capa 0; hasta "la tecla que dice sirve" alto 1010; hasta "y no queda anotado" anotada None
super -M shift -k f -m shift; hasta "la próxima vuelve a aparecer" capa 1; hasta "se va solo" capa 0; hasta "y ahora sí queda anotado" anotada True; foto 2-despues
super -M shift -k f -m shift; sleep .6; super -M shift -k f -m shift; sleep 1.5; hasta "nunca más aparece" capa 0
echo "fallas: $FALLAS"
