# SPDX-License-Identifier: GPL-3.0-only
# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"; for p in uno:calculator dos:text-editor lento:web-browser; do n=${p%:*}; printf '[Desktop Entry]\nType=Application\nName=%s\nIcon=%s\nExec=sh -c "[ %s = lento ] \&\& sleep 2; exec foot -a %s -T %s sleep 90"\n' $n ${p#*:} $n $n $n > "$T/datos/applications/$n.desktop"; done
# Los programas de un grupo con nombre: recordarlos, abrir los que faltan sin repetir, y que lleguen al grupo aunque estés en otro.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
# Lo abierto en cada espacio: "Proyecto:dos,uno 2:otro"
hay() { python3 -c "
import json,subprocess as s
j=lambda k: json.loads(s.check_output(['niri','msg','-j',k])); v=j('windows')
print(*[(w['name'] or str(w['idx']))+':'+','.join(sorted(x['app_id'] for x in v if x['workspace_id']==w['id'])) for w in sorted(j('workspaces'),key=lambda w:w['idx']) if any(x['workspace_id']==w['id'] for x in v)])"; }
hasta() { local d; for i in $(seq 40); do d=$(eval "$2"); [ "$d" = "$3" ] && break; sleep .15; done; if [ "$d" = "$3" ]; then echo "bien  $1"; else echo "MAL   $1: «$d» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
guardado() { python3 -c "import json; print(*[k+':'+','.join(sorted(x['id'] for x in v)) for k,v in json.load(open('$T/config/horyzon/ajustes.json')).get('programas',{}).items()])" 2>/dev/null; }
cerrar() { for p in "$@"; do niri msg action close-window --id "$(niri msg -j windows | python3 -c "import json,sys; print(next(w['id'] for w in json.load(sys.stdin) if w['app_id']=='$p'))")"; done; sleep .6; }
panel() { sleep .3; pulsa 74 26 der; sleep .7; }
niri msg action set-workspace-name Proyecto; ventana uno uno; sleep .4; ventana lento lento; sleep .4; ventana dos dos; sleep .8
panel; foto 1-recordar; pulsa 100 427; hasta "recordar los programas del grupo" guardado "Proyecto:dos,lento,uno"; sleep .4; foto 2-recordados; wtype -k Escape
cerrar lento dos; panel; foto 3-faltan; pulsa 100 427; sleep .3; super -k 2; sleep .2; ventana otro otro
hasta "abre los dos que faltan, en su grupo aunque esté en otro" hay "Proyecto:dos,lento,uno 2:otro"
niri msg action focus-workspace Proyecto; panel; foto 4-completo; wtype -k Escape
niri msg action set-workspace-name Trabajo; hasta "al cambiarle el nombre, los programas van con él" guardado "Trabajo:dos,lento,uno"
cerrar uno dos lento; kill $(interfaz); for i in $(seq 50); do [ -n "$(interfaz)" ] && break; sleep .1; done; sleep 4; hasta "al volver a entrar no abre nada solo" hay "2:otro"
niri msg action focus-workspace Trabajo; panel; foto 5-vacio; pulsa 100 100; sleep .3; wtype -k Escape
# Uno que se desinstaló no traba a los demás, avisa y no se vuelve a pedir; sin nombre, lo recordado queda por si vuelve.
niri msg action unset-workspace-name Trabajo; sleep .6; hasta "sin nombre, lo recordado queda guardado" guardado "Trabajo:dos,lento,uno"; niri msg action set-workspace-name Trabajo
mv "$T/datos/applications/dos.desktop" "$T/dos.desktop"; kill $(interfaz); for i in $(seq 50); do [ -n "$(interfaz)" ] && break; sleep .1; done; sleep 2
panel; pulsa 100 180; sleep .8; foto 6-desinstalado; hasta "el que falta instalar no traba a los demás" hay "Trabajo:lento,uno 2:otro"; hasta "y se saca de la lista" guardado "Trabajo:lento,uno"
# Un nombre que JavaScript ya usa para otra cosa: se recuerda igual que cualquiera.
niri msg action unset-workspace-name Trabajo; niri msg action set-workspace-name constructor; sleep .6; panel; foto 7-constructor; pulsa 100 427; hasta "un grupo que se llama constructor" guardado "Trabajo:lento,uno constructor:lento,uno"; wtype -k Escape
hasta "sin errores en la interfaz" "grep -c 'TypeError\|ReferenceError' '$T/interfaz.log'" 0
echo "fallas: $FALLAS"
