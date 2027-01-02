# antes: mkdir -p "$T/estado/horyzon"; echo '[["org.gnome.Nautilus",2],["brave-browser",1],["no-existe",2]]' > "$T/estado/horyzon/sesion.json"; echo '{"reabrir":true,"fondoCada":60,"fondoUltimo":0,"coloresDelFondo":true}' > "$T/config/horyzon/ajustes.json"
# Reabre lo guardado en su espacio; cambia el fondo solo y saca los colores.
. pruebas/encerrado.sh || exit 1
sleep 3; echo "abiertas: $(niri msg -j windows | python3 -c "import json,sys; print(sorted((w['app_id'],w['workspace_id']) for w in json.load(sys.stdin)))")"
echo "espacios: $(niri msg -j workspaces | python3 -c "import json,sys; print(sorted((w['idx'],w['id'],w['name']) for w in json.load(sys.stdin)))")"
sleep 1; foto 0; python3 -c "
import json;a=json.load(open('$T/config/horyzon/ajustes.json'));print('fondo nuevo:',a.get('fondo'),'| colores:',a.get('tema'))"
