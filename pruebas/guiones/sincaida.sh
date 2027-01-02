# antes: . pruebas/sonido.sh
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
# SPDX-License-Identifier: GPL-3.0-only
# Un parlante y un micrófono que aparecen y desaparecen de golpe (enchufar, desenchufar, reiniciar el servicio): la barra tiene que seguir viva.
barra() { for p in $(pgrep -f "quickshell -p $PWD/interfaz"); do grep -qz "^XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR$" /proc/$p/environ 2>/dev/null && echo $p; done | sort | tr '\n' ' '; }
apar() { { echo "create-node adapter { factory.name=support.null-audio-sink node.name=$1 node.description=$1 media.class=$2 audio.position=[FL FR] priority.session=3000 }"; sleep 30; } | pw-cli > /dev/null 2>&1; }
sleep 1; horyzon mostrar sonido; sleep .5; A=$(barra); echo "barra: $A"
for v in $(seq 8); do
    apar usb1 Audio/Sink & a=$!; apar usb2 Audio/Source & b=$!; sleep .7
    wpctl set-default $(pw-dump | python3 -c "import json,sys; print([o['id'] for o in json.load(sys.stdin) if ((o.get('info') or {}).get('props') or {}).get('node.name')=='usb1'][0])"); sleep .3; q=$(wpctl inspect @DEFAULT_AUDIO_SINK@ | grep -o 'node.name = .*')
    [ $((v % 2)) = 0 ] && { kill $WP; wait $WP 2>/dev/null; }
    pkill -P $a; pkill -P $b; sleep .5
    [ $((v % 2)) = 0 ] && { XDG_CONFIG_HOME=$T/pw wireplumber > "$T/wp.log" 2>&1 & WP=$!; sleep .8; }
    [ "$(barra)" = "$A" ] && echo "bien  vuelta $v ($q): la barra sigue" || { echo "MAL   vuelta $v ($q): se cayó ($(barra))"; A=$(barra); }
done
foto 1
kill $PL $WP $PW
