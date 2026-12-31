# motor: hyprland
# Hyprland adentro de otro no dibuja, así que se controla por lo que él mismo informa.
ver() { hyprctl clients -j | python3 -c "import json,sys;[print('  ',w['class'],'| espacio',w['workspace']['name'],'| flota',w['floating'],'| en',w['at'],'de',w['size']) for w in json.load(sys.stdin)]"; }
hyprctl version | head -1; echo "errores de configuración: $(hyprctl configerrors | grep -c .)"
ventana org.gnome.Nautilus "Carpeta"; sleep 1.2
timeout 4 horyzon cajon discord; sleep 2; echo "baja el cajón:"; ver
timeout 4 horyzon cajon discord; sleep 1; echo "se esconde:"; ver
timeout 4 horyzon cajon discord; sleep 1; echo "vuelve:"; ver
timeout 4 horyzon guardar; sleep 1; echo "guardar la enfocada:"; ver
