# encerrado
# SPDX-License-Identifier: GPL-3.0-only
# Fuzzing de la interfaz: clics, teclas, arrastres y órdenes al azar durante SEGUNDOS. No se tiene que caer ni tirar errores.
# La misma SEMILLA repite las mismas acciones. Encerrado: ve la PC en solo lectura y no llega a ningún programa de verdad.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
SEMILLA=${SEMILLA:-1}; RANDOM=$SEMILLA; echo "semilla $SEMILLA"
[ -e "$HOME/.azar-prueba" ] || { : > "$HOME/.azar-prueba"; } 2>/dev/null && { echo "MAL   no está encerrado: no sigo"; rm -f "$HOME/.azar-prueba"; echo "fallas: 1"; return; }
for i in 1 2 3; do ventana "v$i" "V$i"; done; sleep 1
Q=$(interfaz); M=$(pgrep -P "$Q" -x horyzon)
. pruebas/alazar.sh
fin=$((SECONDS + ${SEGUNDOS:-25})); n=0; : > "$T/acciones.txt"
while [ $SECONDS -lt $fin ]; do
  accion $n
  n=$((n+1)); command sleep .0$((RANDOM % 9 + 1))
  kill -0 "$NI" 2>/dev/null || break
  desbloquear
done
echo "acciones: $n"
if ! kill -0 "$NI" 2>/dev/null; then
  grep -q 'quitting as requested' "$T/niri.log" && echo "bien  cerró la sesión desde el menú: también vale" || { echo "MAL   se cayó el motor de ventanas"; FALLAS=$((FALLAS+1)); }
else
  [ "$(interfaz)" = "$Q" ] && echo "bien  la interfaz no se cayó" || { echo "MAL   se cayó la interfaz"; FALLAS=$((FALLAS+1)); }
  [ "$(pgrep -P "$(interfaz)" -x horyzon)" = "$M" ] && echo "bien  el motor no se cayó" || { echo "MAL   se cayó el motor"; FALLAS=$((FALLAS+1)); }
fi
E=$(sed 's/\x1b\[[0-9;]*m//g' "$T/interfaz.log" | grep -E 'TypeError|ReferenceError|RangeError|Cannot assign|Unable to assign|Binding loop|una vuelta falló|no entiendo' | sed 's/^ *//' | sort | uniq -c | sort -rn)
[ -z "$E" ] && echo "bien  sin errores de la interfaz" || { echo "MAL   errores de la interfaz:"; echo "$E" | head -20 | cut -c1-240; FALLAS=$((FALLAS+1)); }
echo "fallas: $FALLAS"
