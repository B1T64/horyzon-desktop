# SPDX-License-Identifier: GPL-3.0-only
# a mano: es para mirar las imágenes
. pruebas/encerrado.sh || exit 1
foto 01-inicio
horyzon mostrar control; sleep 1; foto 02-control; wtype -k Escape; sleep .3
clic 960 26; sleep .8; foto 03-avisos; wtype -k Escape; sleep .3
horyzon mostrar ajustes; sleep 1.6; foto 04-ajustes; wtype -k Escape; sleep .3
horyzon mostrar notas; sleep .6; wtype "comprar pilas"; sleep 1; foto 05-notas; wtype -k Escape; sleep .5
echo "nota guardada: $(cat $T/datos/horyzon/notas.txt)"
horyzon mostrar buscador "gato"; sleep 1.2; foto 06-buscador; wtype -k Escape
