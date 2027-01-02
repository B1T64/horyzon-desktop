# niri: pruebas/niri_sesion.sh
# antes: python3 -I pruebas/login_falso.py "$R/horyzon-bloqueado-$N" > "$T/login.log" 2>&1 & LO=$!; export XDG_SESSION_ID=7; sleep .5
# SPDX-License-Identifier: GPL-3.0-only
# El sistema sabe si la pantalla está bloqueada (LockedHint), y "loginctl lock-session" la bloquea; "unlock-session" no la abre.
. pruebas/encerrado.sh || exit 1
. pruebas/bloqueo_afuera.sh
