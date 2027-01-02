# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Ponerle nombre a un grupo con clic derecho en la barra: se ve, no corre la barra, sigue al reiniciar la interfaz y vuelve al entrar de nuevo.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
nombres() { niri msg -j workspaces | python3 -c "import json,sys; print(*[w['name'] for w in sorted(json.load(sys.stdin),key=lambda w:w['idx']) if w['name'] and w['name']!='cajon'],sep=',')"; }
hasta() { local d; for i in $(seq 40); do d=$(eval "$2"); [ "$d" = "$3" ] && break; sleep .15; done; if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
guardado() { python3 -c "import json; print(*json.load(open('$T/config/horyzon/ajustes.json')).get('grupos',[]),sep=',')" 2>/dev/null; }
ventana pA A; sleep .8; clic $(icono 1 1 1 0) 26 der; sleep .8; foto 1-panel
clic 200 380; sleep .3; wtype -s 60 "Juegos" -k Return; hasta "clic derecho, escribir y Enter le pone el nombre" nombres Juegos; hasta "y queda guardado" guardado Juegos; sleep .5; foto 2-barra
clic 74 26 der; sleep .8; clic 200 380; sleep .3; wtype -s 60 -M ctrl a -m ctrl -s 60 "Un nombre larguísimo de verdad" -k Return; hasta "uno largo se corta en 24 letras" nombres "Un nombre larguísimo de"; sleep .6; foto 3-largo
super -k 2; sleep .5; niri msg action set-workspace-name Musica; hasta "otro grupo, también" guardado "Un nombre larguísimo de,Musica"
kill $(interfaz); for i in $(seq 50); do [ -n "$(interfaz)" ] && break; sleep .1; done; sleep 1.5; hasta "al reiniciar la interfaz siguen" nombres "Un nombre larguísimo de,Musica"
# Como al entrar de nuevo: niri sin nombres y lo guardado en los ajustes.
kill $INI $(interfaz); sleep 1; cp "$T/config/horyzon/ajustes.json" "$T/a.json"; for n in "Un nombre larguísimo de" Musica; do niri msg action unset-workspace-name "$n"; done; niri msg action focus-workspace 1; hasta "sin la interfaz se los saco" nombres ""
./iniciar >> "$T/interfaz.log" 2>&1 & INI=$!; sleep 2; hasta "al entrar vuelven solos" "nombres | tr , '\n' | sort | paste -sd," "Musica,Un nombre larguísimo de"; foto 4-vuelven
echo "fallas: $FALLAS"
