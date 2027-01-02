# SPDX-License-Identifier: GPL-3.0-only
# Si la interfaz muere grabando, la grabación se corta y el archivo queda sano.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
command -v wf-recorder > /dev/null || { echo "SALTEADO: falta wf-recorder"; exit 77; }
si() { [ "$2" = "$3" ] && echo "bien  $1" || { echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); }; }
graba() { pgrep -fc "wf-recorder.*$T"; }
horyzon mostrar grabar; sleep 1; wtype -k Return # toda la pantalla
for i in 1 2 3 4 5 6; do mover $((i*200)) 600; sleep .5; done
si "está grabando" "$(graba)" 1
kill -9 $(interfaz); for i in $(seq 30); do [ "$(graba)" = 0 ] && break; sleep .2; done
si "sin interfaz, la grabación se corta" "$(graba)" 0
si "y el video dura algo" "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$T"/videos/*.mp4 | awk '{print ($1 > 1)}')" 1
hasta() { for i in $(seq 60); do [ -n "$(interfaz)" ] && return; sleep .25; done; }; hasta; sleep 1
echo "fallas: $FALLAS"
