# SPDX-License-Identifier: GPL-3.0-only
# Lo usan avisabloqueo y avisabloqueohypr, con el logind de mentira.
. pruebas/encerrado.sh || exit 1
FALLAS=0
es() { if [[ $2 == "$3" ]]; then echo "bien  $1: $2"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
# Lo mismo que pide "loginctl lock-session", que en un contenedor sin systemd se niega a andar.
sesion() { gdbus call --system --dest org.freedesktop.login1 --object-path /org/freedesktop/login1 --method "org.freedesktop.login1.Manager.$1Session" "$2" > /dev/null; }
bloqueada() { [ -e "$R/horyzon-bloqueado-$N" ] && echo si || echo no; }
avisado() { grep -E '^(_37|auto): ' "$T/login.log" | tail -1 | cut -d' ' -f2; }
sesion Lock 9; sleep 1; es "bloquear la sesión de otra persona no bloquea esta" "$(bloqueada)" no
sesion Lock 7; sleep 1.5; foto 1-bloqueada; es "loginctl lock-session la bloquea" "$(bloqueada)" si; es "y el sistema lo sabe" "$(avisado)" bloqueada
sesion Unlock 7; sleep 1.5; foto 2-sigue; es "unlock-session no la abre" "$(bloqueada) $(avisado)" "si bloqueada"
kill -9 "$(interfaz)"; sleep 3.5; es "si la interfaz se cae, sigue avisada" "$(bloqueada) $(avisado)" "si bloqueada"
wtype -s 200 prueba -k Return; sleep 1.8; foto 3-abierta; es "con la contraseña se abre y el sistema lo sabe" "$(bloqueada) $(avisado)" "no abierta"
horyzon mostrar bloqueo; sleep 1.5; es "desde el menú también avisa" "$(bloqueada) $(avisado)" "si bloqueada"
kill $LO; echo "fallas: $FALLAS"
