# antes: . pruebas/sonido.sh
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Cada ícono de la barra abre lo suyo, y ninguno te manda a otro panel.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
panel() { niri msg -j layers | python3 -c "
import json,sys; print(' '.join(sorted(c['namespace'].removeprefix('horyzon-') for c in json.load(sys.stdin) if c['layer']=='Overlay' and c['namespace'].startswith('horyzon-'))))"; }
abre() { local d; for i in 1 2 3 4 5 6 7 8; do d=$(panel); [ "$d" = "$2" ] && break; sleep .15; done; if [ "$d" = "$2" ]; then echo "bien  $1: ${d:-nada}"; else echo "MAL   $1: ${d:-nada} (esperaba ${2:-nada})"; FALLAS=$((FALLAS+1)); fi; }
es() { local d; for i in 1 2 3 4 5 6; do d=$(eval "$2"); [[ $d == $3 ]] && break; sleep .15; done; if [[ $d == $3 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
# La pausa es porque el Escape de un teclado recién conectado se pierde si la PC está ocupada.
cerrar() { wtype -s 80 -k Escape -s 40; for i in $(seq 15); do [ -z "$(panel)" ] && return; sleep .1; done; echo "MAL   no cerró con Escape: $(panel)"; FALLAS=$((FALLAS+1)); }
juego() { wpctl status | awk '/Un juego/{sub(/\./,"",$1); print $1; exit}'; }
sleep 1.5
for x in 1888:sesion 1857:control 1826:buscador 1790:copiado 1738:sonido 1640:sistema; do pulsa ${x%:*} 27; abre "ícono de ${x#*:}" ${x#*:}; cerrar; done
# Con un panel abierto, un solo clic en otro ícono pasa a ese; en el mismo, lo cierra; y en la barra vacía o afuera, también.
pulsa 1857 27; abre "control" control; pulsa 1790 27; abre "de control a lo copiado, un clic" copiado; pulsa 1738 27; abre "de lo copiado al sonido, un clic" sonido; sleep .5; pulsa 1738 27; abre "el mismo ícono lo cierra" ""
pulsa 1857 27; abre "control otra vez" control; pulsa 1300 27; abre "la barra vacía lo cierra" ""; pulsa 1857 27; abre "y otra" control; pulsa 500 600; abre "afuera lo cierra" ""
horyzon mostrar buscador; abre "buscador" buscador; pulsa 1888 27; abre "del buscador a apagar, un clic" sesion; cerrar
pulsa 1738 27; sleep .5; foto 1-sonido
pulsa 1698 107; es "la barra cambia el volumen" 'wpctl get-volume @DEFAULT_AUDIO_SINK@' 'Volume: 0.49'
pulsa 1580 215; es "elegir los auriculares" 'wpctl inspect @DEFAULT_AUDIO_SINK@ | grep -o "node.name = .*"' '*auriculares*'
pulsa 1698 298; es "volumen de un programa solo" 'wpctl get-volume $(juego)' 'Volume: 0.49'
pulsa 1526 298; es "callar un programa solo" 'wpctl get-volume $(juego)' '*MUTED*'
pulsa 1698 366; es "volumen del micrófono" 'wpctl get-volume @DEFAULT_AUDIO_SOURCE@' 'Volume: 0.49'
pulsa 1600 446; es "elegir otro micrófono" 'wpctl inspect @DEFAULT_AUDIO_SOURCE@ | grep -o "node.name = .*"' '*camara*'
es "y no te saca del panel" panel sonido; foto 2-sonido; cerrar
pulsa 1738 27 der; es "clic derecho calla todo" 'wpctl get-volume @DEFAULT_AUDIO_SINK@' '*MUTED*'; pulsa 1750 27 der
pw-record "$T/x.wav" >/dev/null 2>&1 & R1=$!; sleep .8; pulsa 1744 27; abre "micrófono en uso" sonido; foto 3-micro; cerrar; kill $R1; sleep .5
horyzon mostrar tiempo; sleep .6; pulsa 1738 382; sleep .3; cerrar; pulsa 1755 27; abre "cuenta regresiva" tiempo; foto 4-tiempo; cerrar
horyzon mostrar control; sleep .5; foto 5-control; cerrar
echo "fallas: $FALLAS"; kill $PL $WP $PW
