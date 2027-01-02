# SPDX-License-Identifier: GPL-3.0-only
# antes: for i in $(seq 10 49); do printf '[Desktop Entry]\nType=Application\nName=Medio %s\nIcon=calculator\nExec=foot -a medio%s -T N sleep 90\n' $i $i > "$T/datos/applications/medio$i.desktop"; done
# antes: for p in 'aaprimero ÁAA primero' 'zzultimo zzz último'; do printf '[Desktop Entry]\nType=Application\nName=%s\nIcon=calculator\nExec=foot -a %s -T N sleep 90\n' "${p#* }" "${p%% *}" > "$T/datos/applications/${p%% *}.desktop"; done
# El botón Todos del buscador: la lista entera de la A a la Z, con mouse y con teclado. Cada programa abre una ventana con su nombre: así se sabe cuál era.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
abre() { local d; for i in $(seq 30); do d=$(niri msg -j windows | python3 -c "import json,sys; print(' '.join(w['app_id'] for w in json.load(sys.stdin)) or 'nada')"); [ "$d" = "$2" ] && break; sleep .15; done
  if [ "$d" = "$2" ]; then echo "bien  $1: $d"; else echo "MAL   $1: «$d» (esperaba «$2»)"; FALLAS=$((FALLAS+1)); fi; for i in $(niri msg -j windows | grep -oE '"id":[0-9]+' | cut -d: -f2); do niri msg action close-window --id "$i"; done; sleep .4; }
abrir() { horyzon mostrar buscador $1; sleep .9; }
BOTON="1222 254"
abrir; foto 1-cerrado; wtype -k Tab; sleep .5; foto 2-todos; wtype -k Return; abre "Tab: el primero de la A a la Z" aaprimero
abrir; pulsa $BOTON; sleep .5; for i in $(seq 30); do wtype -k Next; done; sleep .4; foto 3-final; wtype -k Return; abre "con el botón, y Av Pág hasta el final" zzultimo
abrir; wtype -k Tab; sleep .4; for i in $(seq 30); do wtype -k Next; done; for i in $(seq 30); do wtype -k Prior; done; sleep .3; wtype -k Return; abre "y Re Pág vuelve arriba" aaprimero
abrir; wtype -k Tab; sleep .4; mover 800 500; simulador rueda 200; sleep .8; foto 4-rueda; mover 800 400; sleep .3; clic 800 930; abre "la rueda llega al final y el clic abre el de abajo" zzultimo
abrir; wtype -k Tab; sleep .4; wtype "medio 33"; sleep .5; foto 5-escribiendo; wtype -k Return; abre "con Todos puesto, escribir busca como siempre" medio33
abrir "medio 33"; pulsa $BOTON; sleep .5; foto 6-borra; wtype -k Return; abre "con algo escrito, Todos lo borra y muestra la lista" aaprimero
abrir; wtype -k Tab; sleep .3; wtype -k Tab; sleep .4; foto 7-vuelve; wtype -k Escape
echo "fallas: $FALLAS"
