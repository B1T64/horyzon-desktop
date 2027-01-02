# SPDX-License-Identifier: GPL-3.0-only
# Va primero en todo guion. Suelto, sin probar.sh, mandaría teclas y clics a la sesión de verdad: el 2 de enero de 2027 pasó.
# Sigue solo si no ve los programas de verdad y usa la carpeta que probar.sh arma para él.
[ "$(cat /proc/1/comm)" = bwrap ] && [ -n "$HORYZON_BUS" ] && [ -n "$R" ] && [ "$XDG_RUNTIME_DIR" = "$R" ] && return 0
echo "ERROR: esto se corre con pruebas/probar.sh. Suelto tocaría la sesión de verdad: no sigo"; exit 1
