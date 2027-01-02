. pruebas/encerrado.sh || exit 1
foto 1-vacio
ventana brave-browser "Pestaña nueva"; ventana org.gnome.Nautilus "Carpeta personal"; sleep 1.2; foto 2-ventanas
horyzon mostrar buscador; sleep .8; foto 3-buscador
wtype "dicsord"; sleep .4; foto 4-error-de-tipeo
wtype -M ctrl a -m ctrl; wtype "10 km a millas"; sleep .4; foto 5-cuenta; wtype -k Escape; sleep .3
horyzon cajon discord; sleep 1.5; foto 6-cajon
niri msg windows | grep -E 'Title|Workspace|Floating|Window size'
