# SPDX-License-Identifier: GPL-3.0-only
# El catálogo muestra cada pieza antes de ponerla. Mirarlas no guarda nada, y al cerrarlo no queda ninguna.
. pruebas/comun.sh
. pruebas/piezas.sh
poner '{"clima":{"nombre":"Buenos Aires","lat":-34.6,"lon":-58.4},"sueltas":[{"id":"agua","x":0.9,"y":0.9}]}'
antes=$(lee "a")
horyzon mostrar editar; sleep 1; pulsa 400 300 der; sleep 1.2; foto 1
n=0; for c in sonido hora salud anotar pc llaves herramientas ventanas programas carpetas sesion adornos; do pulsa 520 $((388+38*n)); sleep 1.2; foto "2-$c"; n=$((n+1)); done
wtype -k Escape; sleep .3; pulsa 400 300 der; sleep .4; wtype "r"; sleep 1.5; foto 3-buscar; wtype -M ctrl -k a -m ctrl "una planta"; sleep .8; foto 4-planta
wtype -k Escape; sleep .5
[ "$(lee a)" = "$antes" ] && echo "bien  mirar no guarda nada" || { echo "MAL   al mirar cambió: $(lee "a.get('piezas')")"; FALLAS=$((FALLAS+1)); }
# Ninguna vista previa le saca el teclado al buscador.
pulsa 400 300 der; sleep .5; pulsa 520 502; sleep 1.2; wtype "agujas"; sleep .5; wtype -k Return; debe "buscar después de mirar el cuaderno" "[s['id'] for s in a['sueltas']]" "['agua', 'relojagujas']"
foto 5-puesta
echo "fallas: $FALLAS"
