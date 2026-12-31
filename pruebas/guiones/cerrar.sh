# Con procesos aislados (bwrap): el monitor no ve ni puede tocar los programas reales.
cp /bin/bash "$T/gastador"; "$T/gastador" -c 'while :; do :; done' & G=$!
echo "programas que ve: $(ls -d /proc/[0-9]* | wc -l)"
horyzon mostrar sistema; sleep 3.4; foto 0-lista; clic 1861 328; sleep .4; foto 1-seguro; echo "tras un clic sigue vivo: $(kill -0 $G 2>/dev/null && echo si || echo no)"
clic 1861 328; sleep .5; echo "tras confirmar: $(kill -0 $G 2>/dev/null && echo vivo || echo cerrado)"; sleep 1.6; foto 2-despues; wtype -k Escape
# Rueda sobre un ícono del dock: pasa de una ventana a otra. Y el globito de avisos.
ventana brave-browser "Una"; sleep .5; ventana brave-browser "Dos"; sleep .8; avisar "Brave" brave-browser "Mensaje" "hola"
foco() { niri msg -j focused-window | python3 -c "import json,sys; print(json.load(sys.stdin)['title'])"; }
mover 960 1079; sleep .8; mover 698 1035; sleep 1.2
for i in 1 2 3; do A=$(foco); simulador rueda 1; sleep .6; echo "muesca $i: $A -> $(foco) (tiene que cambiar)"; done; foto 3-dock
