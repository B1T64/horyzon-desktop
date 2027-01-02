# SPDX-License-Identifier: GPL-3.0-only
# Después de escribir en una pieza, el primer clic en otra (o en la barra) tiene que andar, y el teclado vuelve a la ventana.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/piezas.sh
poner "{\"sueltas\":[{\"id\":\"habitos\",\"x\":0.02,\"y\":0.6},{\"id\":\"agua\",\"x\":0.6,\"y\":0.7}]}"
pulsa 960 300
pulsa 200 648; wtype "leer" -k Return; debe "se escribe" "[h['n'] for h in a['piezas']['habitos']['lista']]" "['leer']"
pulsa 1144 720; debe "el primer clic en otra pieza" "a['piezas'].get('agua',{}).get('van')" 4
pulsa 1176 720; debe "y el segundo" "a['piezas'].get('agua',{}).get('van')" 5
pulsa 200 690; wtype "correr" -k Return; debe "se vuelve a escribir" "[h['n'] for h in a['piezas']['habitos']['lista']]" "['leer', 'correr']"
pulsa 873 1035; for i in $(seq 20); do [ "$(a_la_vista)" = 1 ] && break; sleep .15; done; [ "$(a_la_vista)" = 1 ] && echo "bien  el primer clic en el dock" || { echo "MAL   el clic en el dock"; FALLAS=$((FALLAS+1)); }
niri msg action close-window; sleep .6; pulsa 200 690; wtype "nadar" -k Return; sleep .3
pulsa 1780 27; sleep .6; niri msg -j layers | grep -q '"horyzon-copiado"\|horyzon-panel' && echo "bien  el primer clic en la barra" || { echo "MAL   el clic en la barra: $(niri msg -j layers | grep -oE 'horyzon-[a-z]+' | sort -u | tr '\n' ' ')"; FALLAS=$((FALLAS+1)); }
foto 1
echo "fallas: $FALLAS"
