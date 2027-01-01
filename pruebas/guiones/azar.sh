# encerrado
# SPDX-License-Identifier: GPL-3.0-only
# Fuzzing de la interfaz: clics, teclas, arrastres y órdenes al azar durante SEGUNDOS. No se tiene que caer ni tirar errores.
# La misma SEMILLA repite las mismas acciones. Encerrado: ve la PC en solo lectura y no llega a ningún programa de verdad.
. pruebas/comun.sh
SEMILLA=${SEMILLA:-1}; RANDOM=$SEMILLA; echo "semilla $SEMILLA"
[ -e "$HOME/.azar-prueba" ] || { : > "$HOME/.azar-prueba"; } 2>/dev/null && { echo "MAL   no está encerrado: no sigo"; rm -f "$HOME/.azar-prueba"; echo "fallas: 1"; return; }
for i in 1 2 3; do ventana "v$i" "V$i"; done; sleep 1
Q=$(interfaz); M=$(pgrep -P "$Q" -x horyzon)
PANELES=(buscador copiado avisos control notas ajustes sesion musica sistema marcar captura editar atajos tiempo sonido acomodar catalogo "captura texto" "buscador 2+2" nada bloqueo grabar)
# Sin placa de video, Quickshell 0.3.2 se cierra al copiar la pantalla: pide la versión 4 de linux-dmabuf aunque haya la 3.
ls /dev/dri/renderD* > /dev/null 2>&1 || { SINPLACA=1; PANELES=("${PANELES[@]/captura*/control}"); }
ORDENES=(ordenar deshacer guardar reabrir seguir minimizar "acomodar grilla" "acomodar lado" "acomodar principal" "acomodar pestanas" "cajon discord" "cajon terminal" vista)
TECLAS=(Escape Return Tab Left Right Up Down Delete BackSpace space Home End)
uno() { echo "${@:$((RANDOM % $# + 1)):1}"; }
x() { echo $((RANDOM % 1920)); }
y() { case $((RANDOM % 4)) in 0) echo $((8 + RANDOM % 38));; 1) echo $((1000 + RANDOM % 78));; *) echo $((RANDOM % 1080));; esac; } # la barra y el dock, más seguido
fin=$((SECONDS + ${SEGUNDOS:-25})); n=0; : > "$T/acciones.txt"
while [ $SECONDS -lt $fin ]; do
  case $((RANDOM % 16)) in
    0|1|2) o=$(uno "${PANELES[@]}"); a=(horyzon mostrar $o);;
    3) a=(horyzon $(uno "${ORDENES[@]}"));;
    4) a=(wtype -k "$(uno "${TECLAS[@]}")");;
    5) a=(wtype "$(uno hola "a b" 15% ñandú / . prueba)");;
    6) a=(simulador rueda $((RANDOM % 7 - 3)));;
    7) a=(simulador arrastrar "$(x)" "$(y)" "$(x)" "$(y)");;
    8) a=(simulador mouse "$(x)" "$(y)" der);;
    9) a=(avisar Prueba x-office-document "Aviso $n" "$(uno corto "<b>n</b> &amp; <i>" "")");;
    10) a=(ventana "v$n" "V$n");;
    *) a=(simulador mouse "$(x)" "$(y)" izq);;
  esac
  echo "${a[*]}" >> "$T/acciones.txt"
  if [ "${a[1]}" = arrastrar ] || [ "${a[1]}" = mouse ] || [ "${a[1]}" = rueda ]; then WAYLAND_DISPLAY=$H "${a[@]}"; else "${a[@]}"; fi > /dev/null 2>&1
  n=$((n+1)); command sleep .0$((RANDOM % 9 + 1))
  kill -0 "$NI" 2>/dev/null || break
  [ -e "$R/horyzon-bloqueado-$N" ] && { command sleep .6; wtype prueba -k Return; command sleep .8; } # se bloqueó: se entra con la contraseña de mentira
done
echo "acciones: $n"
if ! kill -0 "$NI" 2>/dev/null; then
  grep -q 'quitting as requested' "$T/niri.log" && echo "bien  cerró la sesión desde el menú: también vale" || { echo "MAL   se cayó el motor de ventanas"; FALLAS=$((FALLAS+1)); }
elif L="$T/interfaz.log"; C=$(grep -c 'la interfaz se cerró con' "$L"); [ -n "$SINPLACA" ] && [ "$C" -gt 0 ] && [ "$C" = "$(grep -c 'invalid method 2 .*zwp_linux_dmabuf_v1' "$L")" ]; then
  echo "bien  se cerró $C veces por copiar la pantalla sin placa, y volvió"
else
  [ "$(interfaz)" = "$Q" ] && echo "bien  la interfaz no se cayó" || { echo "MAL   se cayó la interfaz"; FALLAS=$((FALLAS+1)); }
  [ "$(pgrep -P "$(interfaz)" -x horyzon)" = "$M" ] && echo "bien  el motor no se cayó" || { echo "MAL   se cayó el motor"; FALLAS=$((FALLAS+1)); }
fi
E=$(sed 's/\x1b\[[0-9;]*m//g' "$T/interfaz.log" | grep -E 'TypeError|ReferenceError|RangeError|Cannot assign|Unable to assign|Binding loop|una vuelta falló|no entiendo' | sed 's/^ *//' | sort | uniq -c | sort -rn)
[ -z "$E" ] && echo "bien  sin errores de la interfaz" || { echo "MAL   errores de la interfaz:"; echo "$E" | head -20 | cut -c1-240; FALLAS=$((FALLAS+1)); }
echo "fallas: $FALLAS"
