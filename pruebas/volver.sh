# SPDX-License-Identifier: GPL-3.0-only
# Para los guiones que rompen cosas y esperan que vuelvan.
. pruebas/encerrado.sh || exit 1
capas() { niri msg -j layers | python3 -c "import json,sys; print(' '.join(sorted({c['namespace'].removeprefix('horyzon-') for c in json.load(sys.stdin)})))"; }
mot() { pgrep -P "$(interfaz)" -x horyzon; }
# Hasta que la orden diga algo que cumpla el patrón: aguanta "cuanto" décimas
hasta() { local d; for i in $(seq $(($2 * ${HORYZON_LENTO:-1}))); do d=$($3); [[ $d == $4 ]] && break; sleep .1; done; if [[ $d == $4 ]]; then echo "bien  $1: $d"; else echo "MAL   $1: $d (esperaba $4)"; FALLAS=$((FALLAS+1)); fi; }
distinto() { local n; n=$($1); [ -n "$n" ] && [ "$n" != "$2" ] && echo volvió; }
nuevo() { distinto mot "$M"; }; nueva() { distinto interfaz "$Q"; }
