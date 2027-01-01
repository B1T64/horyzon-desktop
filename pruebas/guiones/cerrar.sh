# SPDX-License-Identifier: GPL-3.0-only
# El botón Cerrar del monitor, con un programa de mentira que gasta tres núcleos unos segundos: con uno solo, la fila se movía entre un clic y el otro.
FALLAS=0; es() { if [ "$2" = "$3" ]; then echo "bien  $1: $2"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
vive() { kill -0 $G 2>/dev/null && echo vivo || echo cerrado; }
# Procesos a la vista que no nacieron de esta prueba. Con uno solo no se hace ningún clic: Cerrar podría caerle a él.
ajenos() { local p; for p in /proc/[0-9]*; do grep -qsz "^XDG_RUNTIME_DIR=$R$" "$p/environ" || { [ -d "$p" ] && [ "$(awk '/^State/{print $2}' "$p/status" 2>/dev/null)" != Z ] && cat "$p/comm"; }; done 2>/dev/null; }
cp /bin/bash "$T/gastador"; "$T/gastador" -c 'for i in 1 2; do (while :; do :; done) & done; while :; do :; done' & G=$!
horyzon mostrar sistema; sleep 3.4; foto 0-lista
A=$(ajenos | sort -u | paste -sd' '); es "programas ajenos a la vista" "${A:-ninguno}" ninguno
if [ -z "$A" ]; then
  clic 1861 328; sleep .4; foto 1-seguro; es "tras un clic" "$(vive)" vivo
  clic 1861 328; sleep .5; es "tras confirmar" "$(vive)" cerrado; sleep 1.6; foto 2-despues
fi
pkill -x gastador; wtype -k Escape
# Rueda sobre un ícono del dock: pasa de una ventana a otra. Y el globito de avisos.
ventana brave-browser "Una"; sleep .5; ventana brave-browser "Dos"; sleep .8; avisar "Brave" brave-browser "Mensaje" "hola"
foco() { niri msg -j focused-window | python3 -c "import json,sys; print(json.load(sys.stdin)['title'])"; }
mover 960 1079; sleep .8; mover 698 1035; sleep 1.2
for i in 1 2 3; do A=$(foco); simulador rueda 1; sleep .6; B=$(foco); es "muesca $i cambia de ventana" "$([ "$A" != "$B" ] && echo si || echo no)" si; done; foto 3-dock
echo "fallas: $FALLAS"
