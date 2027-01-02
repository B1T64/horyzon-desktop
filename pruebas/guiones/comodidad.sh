# vistas del dock, ventana que sigue, buscar desde la vista, monitor, capturas, QR
. pruebas/encerrado.sh || exit 1
ventana brave-browser "Una página"; sleep .4; ventana brave-browser "Otra página"; sleep .4; ventana org.gnome.Nautilus "Pantalla en pantalla"; sleep 1.2
estado() { niri msg -j windows | python3 -c "import json,sys; print([(w['title'],w['workspace_id'],w['is_floating']) for w in json.load(sys.stdin) if w['title']==sys.argv[1]])" "$1"; }
echo "video antes: $(estado 'Pantalla en pantalla')"; niri msg action focus-workspace-down; sleep .8; echo "video después: $(estado 'Pantalla en pantalla')"; foto 0-sigue; niri msg action focus-workspace-up; sleep .8
X=$(python3 -c "
import json;a=json.load(open('$T/ajustes.json'))['fijadas'];print(a.index(next(x for x in a if 'brave' in x)),len(a))"); echo "dock: $X"
avisar "Archivos" folder "Copia lista" "x"
mover 960 1079; sleep .8; mover 698 1035; sleep 1; echo "miniaturas: $(ls "$R"/horyzon-copias-$N/*.ppm 2>/dev/null | wc -l) (2)"; foto 1-miniaturas; sleep .2; mover 760 1035; sleep .8; foto 1b-otra
mover 300 400; sleep 1.2; echo "fotos que quedan: $(ls "$R"/horyzon-copias-$N/*.ppm 2>/dev/null | wc -l) (0)"
horyzon vista; sleep .8; wtype cal; sleep 1; foto 2-escribir-en-vista; wtype -k Escape; sleep .3
horyzon vista; sleep .6; wtype -k Escape; sleep .6; echo "vista cerrada con Escape: $(niri msg -j overview-state)"
sleep 60 & D=$!; horyzon mostrar sistema; sleep 3.5; foto 3-sistema; wtype -k Escape; kill $D
