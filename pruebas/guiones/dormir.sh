# antes: python3 -I pruebas/login_falso.py "$R/horyzon-bloqueado-$N" > "$T/login.log" 2>&1 & LO=$!; sleep .5
# SPDX-License-Identifier: GPL-3.0-only
# Dormir la PC sin pasar por el menú (botón de encendido, tapa, systemctl suspend): tiene que quedar bloqueada antes.
. pruebas/encerrado.sh || exit 1
FALLAS=0
es() { if [[ $2 == $3 ]]; then echo "bien  $1: $2"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
bloqueada() { [ -e "$R/horyzon-bloqueado-$N" ] && echo si || echo no; }
ventana secreta "documento privado"; sleep .5
es "pide el freno" "$(grep -c '^freno: sleep Horyzon delay' "$T/login.log")" 1
kill -USR1 $LO; sleep 1.5; foto 1-dormida
es "se durmió" "$(grep '^se duerme' "$T/login.log")" "se duerme al soltarse el freno, pantalla bloqueada"
sleep 5; es "al despertar lo pide de nuevo" "$(grep -c '^freno' "$T/login.log")" 2
kill -USR1 $LO; sleep 1; es "dormirla ya bloqueada" "$(grep '^se duerme' "$T/login.log" | tail -1)" "se duerme al soltarse el freno, pantalla bloqueada"
wtype prueba; wtype -k Return; sleep 1.5; es "con la contraseña se abre" "$([ "$(bloqueada)" = no ] && echo abierta)" abierta
sleep 4; kill -9 "$(interfaz)"; sleep 4; es "si la interfaz se cae no queda el freno viejo" "$(pgrep -cx systemd-inhibit)" 1
kill $LO; echo "fallas: $FALLAS"
