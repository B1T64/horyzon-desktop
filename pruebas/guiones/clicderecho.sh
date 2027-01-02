# SPDX-License-Identifier: GPL-3.0-only
# antes: printf '[Desktop Entry]\nType=Application\nName=Quetzal\nIcon=calculator\nExec=foot -a quetzal -T N sleep 90\n' > "$T/datos/applications/quetzal.desktop"
# antes: python3 -c "import json; f='$T/ajustes.json'; a=json.load(open(f)); a['barra']={'borde':'arriba','lejos':8,'izquierda':['nomolestar','escritorio'],'medio':[],'derecha':['indicadores']}; json.dump(a,open(f,'w'))"
# antes: mkdir -p "$T/falsos"; rm -f "$T/abierto"; printf '#!/bin/sh\necho "$1" > "%s/abierto"\n' "$T" > "$T/falsos/xdg-open"; chmod +x "$T/falsos/xdg-open"; export PATH=$T/falsos:$PATH; echo 'XDG_DESKTOP_DIR="$HOME/Mi escritorio"' > "$T/config/user-dirs.dirs"
# Lo que se encuentra con el mouse sin saber un atajo: fijar un programa cerrado desde el buscador, ver que los avisos están callados,
# la carpeta Escritorio, y el menú del fondo desde lo vacío de la barra. La barra lleva tres piezas: así se sabe dónde está cada una.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
capa() { niri msg -j layers | grep -c "\"horyzon-$1\""; }
hasta() { local d; for i in $(seq 30); do d=$(eval "$2"); [ "$d" = "$3" ] && break; sleep .15; done; if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
# El renglón número $3 (desde 0) de un menú abierto en $1,$2.
renglon() { pulsa $(($1+80)) $(($2+6+34*$3+17)); }
fijado() { python3 -c "import json; print('quetzal' in (json.load(open('$T/config/horyzon/ajustes.json')).get('fijadas') or []))" 2>/dev/null || echo False; }
buscado() { horyzon mostrar buscador quetzal; sleep .9; pulsa 800 315 der; sleep .6; }

buscado; foto 1-cerrado; hasta "clic derecho en un programa cerrado no lo abre" a_la_vista 0; hasta "sale el menú" "capa menu" 1
renglon 800 315 1; hasta "se fija en el dock" fijado True; sleep .5; foto 2-fijado
buscado; renglon 800 315 1; hasta "y se quita" fijado False
buscado; renglon 800 315 0; hasta "Abrir lo abre" a_la_vista 1

NOMOLESTAR="34 27" CARPETA="72 27" INDICADOR="1886 27"
avisar uno "" Hola ""; hasta "sin No molestar, el aviso sale" "capa emergentes" 1; sleep 7
pulsa $NOMOLESTAR; sleep .6; foto 3-callado; avisar dos "" Hola ""; sleep .8; hasta "con No molestar no sale" "capa emergentes" 0
pulsa $INDICADOR; sleep .6; foto 4-avisa; avisar tres "" Hola ""; hasta "el ícono de la barra lo apaga" "capa emergentes" 1

pulsa $CARPETA; hasta "Escritorio abre la carpeta que dice el sistema" "cat '$T/abierto'" "$HOME/Mi escritorio"

pulsa 600 27 der; sleep .6; foto 5-barra; hasta "clic derecho en lo vacío de la barra" "capa menu" 1
renglon 600 27 7; hasta "es el menú del fondo: Ajustes" "capa ajustes" 1
pulsa 600 27; hasta "y el clic común sigue cerrando" "capa ajustes" 0
python3 -c "import json; f='$T/config/horyzon/ajustes.json'; a=json.load(open(f)); a['barra']={'borde':'abajo','lejos':8,'izquierda':[],'medio':[],'derecha':[]}; json.dump(a,open(f,'w'))"; kill $(interfaz); sleep 3.5
pulsa 600 1053 der; sleep .6; foto 6-abajo; hasta "con la barra abajo también" "capa menu" 1
renglon 600 788 7; hasta "y cae donde está el mouse, sin salirse" "capa ajustes" 1
echo "fallas: $FALLAS"
