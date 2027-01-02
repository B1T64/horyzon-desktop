. pruebas/encerrado.sh || exit 1
horyzon mostrar ajustes; sleep 1.2; clic 1120 633; sleep 1.2; foto 1-celeste
clic 1184 730; sleep 1; foto 2-brasas; grep -h include $T/config/horyzon/niri.kdl; wtype -k Escape
ventana org.gnome.Nautilus "se va a cerrar"; sleep 1.2; niri msg action close-window; sleep .14; foto 3-cerrando
horyzon mostrar ajustes; sleep .8; clic 1258 730; sleep .8; wtype -k Escape; ventana org.gnome.Nautilus "se va a cerrar"; sleep 1.2; niri msg action close-window; sleep .12; foto 4-lampara
sleep .5; grep -iE 'shader|error' $T/niri.log | grep -viE 'optional|EGL|portal' | head -5
clic 700 1035 der; sleep .6; foto 5-menu-dock; wtype -k Escape; mover 960 500; sleep .6
echo "ajustes guardados: $(tr -d ' \n' < $T/config/horyzon/ajustes.json)"
