# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Una ventana que no acepta ser chica, como Modrinth: entra igual, dibujada achicada, y no empuja a las otras.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
printf 'import QtQuick\nimport Quickshell\nFloatingWindow { title: "M"; color: "#c06030"; minimumSize: Qt.size(1100, 700); Rectangle { anchors { right: parent.right; bottom: parent.bottom } width: 60; height: 60; color: "#40c040" } }\n' > "$T/minima.qml"
# Con el mismo Quickshell que la barra, esté instalado o en .trabajo.
abrirM() { env "$(tr '\0' '\n' < /proc/$QS/environ | grep '^LD_LIBRARY_PATH=' || echo A=)" "$(readlink /proc/$QS/exe)" -p "$T/minima.qml" > "$T/minima.log" 2>&1 & }
# Dónde se ve cada una, y si pasa de la pantalla.
lugares() { python3 -c "
import json,subprocess as s
for w in sorted(json.loads(s.check_output(['niri','msg','-j','windows'])),key=lambda w:w['title']):
    l=w['layout']; q=l['tile_pos_in_workspace_view']; a,b=l['tile_size']
    print(w['title']+(':%d,%d'%tuple(q) if q else ':afuera')+' %dx%d'%(a,b)+(' SE PASA' if not q or q[0]<0 or q[0]+a>1921 else '')+(' pide %dx%d'%tuple(l['window_size']) if w['title']=='M' else ''),end=' | ')"; }
estan() { local d; for i in $(seq 60); do d="$(lugares)"; [[ $d == $2 ]] && break; sleep .15; done; if [[ $d == $2 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
abrirM; estan "sola: todo" "M:12,58 1896x1010* | "
ventana b B; estan "dos: la mitad cada una" "B:966,58 942x1010 | M:12,58 942x1010 pide 11*"; sleep .6; foto 1-dos
ventana c C; estan "tres: nadie se sale" "B:966,58 942x499 | C:966,569 942x499 | M:12,58 942x1010 pide 11*"
ventana d D; estan "cuatro: le toca un cuadro como a las demás" "B:12,569 942x499 | C:966,58 942x499 | D:966,569 942x499 | M:12,58 942x499 pide 1*"; sleep .6; foto 2-cuatro
# Correrla: cambia de lugar con la otra, y siguen entrando todas.
niri msg action focus-window --id "$(niri msg -j windows | python3 -c "import json,sys; print(next(w['id'] for w in json.load(sys.stdin) if w['title']=='M'))")"
super -M shift -k Right -m shift; estan "correrla la cambia de lugar con la de al lado" "B:12,569 942x499 | C:12,58 942x499 | D:966,569 942x499 | M:966,58 942x499 pide 1*"
horyzon acercar; sleep .8; foto 3-cerca; horyzon acercar; sleep .5
# A mano: los bordes se mueven, y volver a elegir los cuadros los empareja.
super -k KP_Add; super -k equal; sleep .5; lugares; echo
horyzon acomodar grilla; estan "elegir los cuadros empareja" "B:12,569 942x499 | C:12,58 942x499 | D:966,569 942x499 | M:966,58 942x499 pide 1*"
for f in lado principal pestanas espiral grilla; do horyzon acomodar $f; sleep .5; echo "        $f: $(lugares)"; done
estan "y volver de cualquier forma a los cuadros" "*942x499*942x499*942x499*M:*942x499*"; [[ $(lugares) == *PASA* ]] && { echo "MAL   una se pasa"; FALLAS=$((FALLAS+1)); }
echo "fallas: $FALLAS"
