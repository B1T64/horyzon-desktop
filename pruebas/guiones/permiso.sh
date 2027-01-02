# antes: export DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS; python3 -I pruebas/polkit_falso.py 2500 > "$T/polkit.log" 2>&1 & sleep .8
. pruebas/encerrado.sh || exit 1
sleep 3; foto 1-permiso; wtype -k Escape; sleep 1; foto 2-cancelado; cat "$T/polkit.log"
