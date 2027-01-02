# encerrado
# disco chico: config estado
# antes: export HORYZON_PACIENCIA=$((3 * ${HORYZON_LENTO:-1}))
# SPDX-License-Identifier: GPL-3.0-only
# Chaos testing: mientras alguien usa el escritorio, se rompen cosas al azar durante SEGUNDOS, también varias a la vez. Mientras dura puede fallar
# lo que sea menos perder las ventanas o la sesión; al parar, todo tiene que volver solo. La misma SEMILLA repite las elecciones, no los tiempos.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/alazar.sh
SEMILLA=${SEMILLA:-1}; RANDOM=$SEMILLA; echo "semilla $SEMILLA"; L=${HORYZON_LENTO:-1}
[ -e "$HOME/.azar-prueba" ] || { : > "$HOME/.azar-prueba"; } 2>/dev/null && { echo "MAL   no está encerrado: no sigo"; rm -f "$HOME/.azar-prueba"; echo "fallas: 1"; return; }
PROPIO=$XDG_CONFIG_HOME/horyzon/ajustes.json; PUERTA=$R/horyzon-$N.sock
mot() { pgrep -r R,S,D,T -P "$(interfaz || echo 1)" -x horyzon; } # los ya muertos no cuentan: Quickshell se reinicia solo y deja anotado al anterior
capas() { niri msg -j layers 2>/dev/null | python3 -c "import json,sys; print(' '.join(sorted({c['namespace'].removeprefix('horyzon-') for c in json.load(sys.stdin)})))" 2>/dev/null; }
pedir() { python3 - "$PUERTA" "$1" 2>/dev/null <<'P'
import socket,sys
s=socket.socket(socket.AF_UNIX); s.settimeout(2); s.connect(sys.argv[1]); s.sendall((sys.argv[2]+"\n").encode())
P
}
bien() { echo "bien  $1"; }; mal() { echo "MAL   $1"; FALLAS=$((FALLAS+1)); }
# Hasta que se cumpla la orden, "cuanto" segundos como mucho.
hasta() { local f=$((SECONDS + $2 * L)) d=$SECONDS q=$1; shift 2; until "$@"; do [ $SECONDS -ge $f ] && { mal "$q: no en $((SECONDS - d)) s"; return 1; }; command sleep .2; done; bien "$q ($((SECONDS - d)) s)"; }

# ---- Las fallas
golpes=0
caer() { # parte señal
  [ "$1" = interfaz ] && { [ $golpes -ge 5 ] && return; golpes=$((golpes + 1)); } # cada caída la hace esperar más: con muchas no alcanza el tiempo
  local p; p=$($1); [ -n "$p" ] && kill -"$2" $p; }
pausa() { local p; p=$($1); [ -n "$p" ] && { kill -STOP $p; (command sleep "$2"; kill -CONT $p) 2>/dev/null & }; }
FALLA=(
  "caer mot 9" "caer mot SEGV" "caer interfaz 9" "caer interfaz SEGV"
  "pausa mot 1" "pausa interfaz 1" "pausa mot 60" "pausa interfaz 60" # 60: no vuelve, lo tiene que notar el otro
  llenar vaciar basura cortado borrado puerta copias gritos multitud avisos pantalla titulos juntas)
llenar() { dd if=/dev/zero of="$XDG_CONFIG_HOME/relleno" bs=64k status=none; dd if=/dev/zero of="$XDG_STATE_HOME/relleno" bs=64k status=none; }
vaciar() { rm -f "$XDG_CONFIG_HOME/relleno" "$XDG_STATE_HOME/relleno"; }
basura() { head -c $((RANDOM % 3000)) /dev/urandom > "$PROPIO"; }
cortado() { printf '{"tema": {"acento": "#ff00' > "$PROPIO"; }
borrado() { rm -rf "$XDG_CONFIG_HOME/horyzon" "$XDG_STATE_HOME/horyzon"; }
puerta() { rm -f "$PUERTA"; }
copias() { rm -rf "$R/horyzon-copias-$N"; }
gritos() { pedir "$(head -c 200000 /dev/zero | tr '\0' '{')"; pedir '{"hace": 7}'; pedir 'no soy json'; } # pedidos rotos
multitud() { python3 - "$PUERTA" 2>/dev/null <<'P' &
import socket,sys,time
l=[]
for i in range(60):
    s=socket.socket(socket.AF_UNIX); s.settimeout(1); s.connect(sys.argv[1]); s.send(b'{"hace":"most'); l.append(s)
time.sleep(3)
P
}
avisos() { for k in $(seq 25); do avisar "Prueba $k" dialog-information "Aviso $k" "de golpe" & done 2>/dev/null; }
pantalla() { swaymsg output HEADLESS-1 resolution "$(uno 800x600 1280x720 1024x1366 1920x1080)" > /dev/null; }
titulos() { foot -a raro -T "$(head -c 3000 /dev/urandom | tr -dc '[:print:]')" sleep 3 > /dev/null 2>&1 & }
juntas() { for k in 1 2 3; do ${FALLA[RANDOM % (${#FALLA[@]} - 1)]}; done; }

# ---- Antes: que esté sano, y cuánto gasta
# Un clic al azar puede caer en la X de la barra: esa ventana no se perdió, y queda anotado que se le pidió cerrarse. O en "Forzar cierre": termina con 137 sin que nadie se lo pida.
# Y foot 1.25 se cae solo si la ventana se achica después de seleccionar con el mouse (codeberg.org/dnkl/foot/issues/2435): 139 o 134. Se dice, pero no es una ventana que perdió el escritorio.
rm -f "$T"/testigo*; for i in 1 2 3; do { WAYLAND_DEBUG=client foot -a "testigo$i" -T "Testigo $i" sleep 600; echo $? > "$T/testigo$i.salida.txt"; } 2>&1 > /dev/null | grep --line-buffered 'xdg_toplevel.*\.close()' > "$T/testigo$i.cerrar" & done; sleep 1.5
testigos() { echo $(($(niri msg -j windows | grep -o '"app_id":"testigo' | wc -l) + $(idas))); }
idas() { local i n=0; for i in 1 2 3; do { [ -s "$T/testigo$i.cerrar" ] || grep -qx '137\|139\|134' "$T/testigo$i.salida.txt" 2>/dev/null; } && n=$((n+1)); done; echo $n; }
gasto() { local p; for p in $(interfaz) $(mot); do echo "$(ls /proc/$p/fd | wc -l) $(awk '/VmRSS/{print int($2/1024)}' /proc/$p/status)"; done | paste -sd' '; }
PANELES=("${PANELES[@]/sesion/control}"); PANELES=("${PANELES[@]/bloqueo/control}") # cerrar la sesión es otra prueba; bloquear va al final
antes=$(gasto); [ "$(testigos)" = 3 ] && bien "sano para empezar" || mal "no arrancó sano"

# ---- El desastre
fin=$((SECONDS + ${SEGUNDOS:-25})); n=0; fallas=0; : > "$T/acciones.txt"
while [ $SECONDS -lt $fin ] && kill -0 "$NI" 2>/dev/null; do
  for k in $(seq $((RANDOM % 8 + 1))); do accion $n; n=$((n+1)); command sleep .0$((RANDOM % 9 + 1)); done
  f=${FALLA[RANDOM % ${#FALLA[@]}]}; echo "CAOS $f" >> "$T/acciones.txt"; $f > /dev/null 2>&1; fallas=$((fallas+1))
done
echo "acciones: $n, fallas provocadas: $fallas ($(grep -c 'CAOS caer' "$T/acciones.txt") caídas)"
vaciar; swaymsg output HEADLESS-1 resolution 1920x1080 > /dev/null

# ---- Después: tiene que volver solo
if ! kill -0 "$NI" 2>/dev/null; then
  grep -q 'quitting as requested' "$T/niri.log" && bien "cerró la sesión desde un menú: no hay más para mirar" || mal "se cayó el motor de ventanas"
  echo "fallas: $FALLAS"; return
fi
con() { [[ " $(capas) " == *" $1 "* ]]; }; sin() { ! con "$1"; }
completo() { [ "$(interfaz | wc -w)" = 1 ] && [ "$(mot | wc -w)" = 1 ] && con barra && con dock && con fondo; }
atiende() { horyzon mostrar nada; command sleep .3; horyzon mostrar buscador; command sleep .5; con buscador; } 2>/dev/null
guarda() { pedir '{"hace":"ajustar","parche":{"caos":'$SEMILLA'}}'; command sleep .3; python3 -c "import json,sys; sys.exit(json.load(open(sys.argv[1])).get('caos')!=$SEMILLA)" "$PROPIO" 2>/dev/null; }
avisa() { avisar Prueba dialog-information "Ya pasó" "" 2>/dev/null; }
hasta "barra, dock y fondo de vuelta" 45 completo
hasta "los paneles abren" 15 atiende; horyzon mostrar nada 2>/dev/null
hasta "los ajustes se guardan" 10 guarda
hasta "los avisos llegan" 10 avisa
n=$(cat "$T"/testigo*.salida.txt 2>/dev/null | grep -cx "139\|134"); [ "$n" -gt 0 ] && echo "dice  foot se cayó solo: $n"
t=$(testigos); [ "$t" = 3 ] && bien "las ventanas siguen, menos las que se cerraron o forzaron con un clic: $(idas)" || mal "quedaron $t ventanas de 3"
sleep 1; foto despues; ahora=$(gasto)
python3 - $antes $ahora <<'P' || mal "gasta mucho más que antes"
import sys; v=list(map(int,sys.argv[1:])); print('archivos abiertos y MB, interfaz y motor:',v[:4],'->',v[4:]); sys.exit(len(v)!=8 or any(b>a*2+40 for a,b in zip(v[:4],v[4:])))
P

# ---- Bloqueada no se abre aunque se caiga todo
cerrada() { [ -e "$R/horyzon-bloqueado-$N" ]; }; abierto() { ! cerrada; }
horyzon mostrar bloqueo; hasta "se bloquea" 8 cerrada; sleep 1
kill -9 $(mot) $(interfaz); sleep 1; foto bloqueada-rota; cerrada && bien "sin interfaz, sigue bloqueada" || mal "se desbloqueó al caerse"
hasta "vuelve bloqueada" 45 eval 'completo && cerrada'; sleep 1; foto bloqueada
wtype mala -k Return; sleep 2; cerrada && bien "otra contraseña no entra" || mal "entró con cualquier contraseña"
sleep 1; wtype prueba -k Return; hasta "con la contraseña entra" 10 abierto
echo "fallas: $FALLAS"
