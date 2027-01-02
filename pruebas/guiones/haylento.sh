# SPDX-License-Identifier: GPL-3.0-only
# antes: M=$T/motor; rm -rf "$M"; mkdir -p "$M"; ln -s "$HORYZON_MOTOR-fondo" "$M/horyzon-fondo"; printf '#!/bin/sh\n[ "$1" = hay ] && [ -e "%s/falla" ] && { m=$(cat "%s/falla"); rm "%s/falla"; [ "$m" = lento ] && exec sleep 8; exit 127; }\nexec "%s" "$@"\n' "$M" "$M" "$M" "$HORYZON_MOTOR" > "$M/horyzon"; chmod +x "$M/horyzon"; export HORYZON_MOTOR=$M/horyzon
# Con la pantalla bloqueada se cae la interfaz, y el motor tarda en decir si la sesión sigue (PC muy cargada) o no puede (una actualización a medias): tiene que volver igual, o no hay dónde poner la contraseña.
. pruebas/encerrado.sh || exit 1
FALLAS=0
es() { if [[ $2 == "$3" ]]; then echo "bien  $1: $2"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
bloqueada() { [ -e "$R/horyzon-bloqueado-$N" ] && echo si || echo no; }
for m in lento roto; do
  horyzon mostrar bloqueo; sleep 1.5; echo $m > "$M/falla"; kill -9 "$(interfaz)"
  for i in $(seq 30); do sleep .4; [ -n "$(interfaz)" ] && break; done; sleep 2.5; foto $m
  es "$m: la interfaz volvió" "$([ -n "$(interfaz)" ] && echo si)" si; es "$m: bloqueada" "$(bloqueada)" si
  wtype -s 200 prueba -k Return; sleep 1.8; es "$m: con la contraseña se abre" "$(bloqueada)" no
done
echo "fallas: $FALLAS"
