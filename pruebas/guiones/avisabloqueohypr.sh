# motor: hyprland
# antes: python3 -I pruebas/login_falso.py "$R/horyzon-bloqueado-$N" > "$T/login.log" 2>&1 & LO=$!; export XDG_SESSION_ID=7; sleep .5
# SPDX-License-Identifier: GPL-3.0-only
# Lo mismo que avisabloqueo, en Hyprland: ahí lo avisa la interfaz.
. pruebas/encerrado.sh || exit 1
. pruebas/bloqueo_afuera.sh
