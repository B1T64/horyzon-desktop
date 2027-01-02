#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# niri como sesión de verdad (así avisa a logind que está bloqueada), pero adentro de la prueba: con WSL_DISTRO_NAME no va a buscar la pantalla real.
n=niri; [ -x bin/niri ] && n=bin/niri
WSL_DISTRO_NAME=prueba XDG_SESSION_ID=7 NIRI_DISABLE_SYSTEM_MANAGER_NOTIFY=1 exec "$n" --session "$@"
