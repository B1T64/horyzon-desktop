# motor: hyprland
# antes: python3 -I pruebas/login_falso.py "$R/horyzon-bloqueado-$N" > "$T/login.log" 2>&1 & LO=$!; export XDG_SESSION_ID=7; sleep .5
# SPDX-License-Identifier: GPL-3.0-only
# Bloquear cuando Hyprland no puede dibujar (acá se congela la pantalla de mentira): a los 5 s lo rechaza. Cuando vuelve a dibujar tiene que estar nuestra pantalla de bloqueo, no su cartel de error sin dónde poner la contraseña.
. pruebas/encerrado.sh || exit 1
FALLAS=0
es() { if [[ $2 == "$3" ]]; then echo "bien  $1: $2"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
avisado() { sed -n 's/^auto: //p' "$T/login.log" | tail -1; }
ventana secreta "documento privado"; sleep .5
kill -STOP $SW; sleep .5; horyzon mostrar bloqueo; sleep 7.5; echo "        mientras no dibuja: $(sed -n 's/^auto: //p' "$T/login.log" | xargs)"
kill -CONT $SW; sleep 7; foto 1-vuelve; es "cuando vuelve está bloqueada" "$(avisado)" bloqueada
wtype -s 200 prueba -k Return; sleep 1.8; foto 2-abierta; es "con la contraseña se abre" "$([ -e "$R/horyzon-bloqueado-$N" ] || avisado)" abierta
kill $LO; echo "fallas: $FALLAS"
