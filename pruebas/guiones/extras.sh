# fijar y quitar del dock, cajón propio, colores del fondo, cuenta regresiva, archivos, bajar volumen de la nada
. pruebas/encerrado.sh || exit 1
clic 755 1035 der; sleep .5; foto 0-menu; clic 755 942; sleep 1; echo "fijadas: $(python3 -c "import json;print(len(json.load(open('$T/config/horyzon/ajustes.json')).get('fijadas',[])))") (antes 10)"
clic 786 1035 der; sleep .5; clic 786 974; sleep 1; foto 1-cajon-propio; echo "cajones: $(python3 -c "import json;print([c['titulo'] for c in json.load(open('$T/config/horyzon/ajustes.json')).get('cajon',[])])")"
mover 300 500; horyzon mostrar ajustes; sleep 1.5; clic 1000 200; sleep 1.5; clic 1232 683; sleep 1.2; foto 2-colores-del-fondo; wtype -k Escape
clic 960 26; sleep .6; clic 640 350; sleep .4; sleep .3; foto 3-cuenta; wtype -k Escape
mkdir -p "$T/casa"; horyzon mostrar buscador "horyzon.kdl"; sleep 2.5; foto 4-archivo; wtype -k Escape
horyzon color; sleep 1; clic 1500 700; sleep .8; foto 5-color
horyzon mostrar sesion; sleep .6; foto 6-sesion; wtype -k Escape; horyzon mostrar atajos; sleep .8; foto 7-atajos
