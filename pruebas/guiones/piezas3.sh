# SPDX-License-Identifier: GPL-3.0-only
# Salud y fechas: que avisen una vez, que entiendan lo que se escribe y que las cuentas den bien.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/piezas.sh
HOY=$(date +%F)
poner "{\"sueltas\":[{\"id\":\"remedios\",\"x\":0.02,\"y\":0.1},{\"id\":\"cumples\",\"x\":0.25,\"y\":0.1},{\"id\":\"jornada\",\"x\":0.5,\"y\":0.1},{\"id\":\"descanso\",\"x\":0.7,\"y\":0.1},{\"id\":\"respirar\",\"x\":0.02,\"y\":0.8},{\"id\":\"intervalos\",\"x\":0.25,\"y\":0.8}],\"piezas\":{\"remedios\":{\"lista\":[{\"n\":\"Vitamina\",\"h\":\"00:00\"},{\"n\":\"Calcio\",\"h\":\"23:59\"}]},\"cumples\":{\"lista\":[{\"n\":\"Ana\",\"d\":$((10#$(date +%d))),\"m\":$((10#$(date +%m))),\"a\":1990},{\"n\":\"Beto\",\"d\":29,\"m\":2,\"a\":null}]}}}"
pulsa 960 480; foto 1
# El de las 00:00 quedó sin tomar: avisa una vez. Se marca con un clic. Uno nuevo cuya hora ya pasó empieza mañana.
pulsa 150 154; debe "tomado" "[r.get('tomado') or '' for r in a['piezas']['remedios']['lista']]==['$HOY','']" True
pulsa 190 226; wtype "20:30 Hierro" -k Return; debe "uno nuevo, por hora" "[r['h']+r['n'] for r in a['piezas']['remedios']['lista']]" "['00:00Vitamina', '23:59Calcio', '20:30Hierro']"
pulsa 560 226; wtype "31/2 Nadie" -k Return; sleep .4; foto 2-mal; wtype -M ctrl -k a -m ctrl "14/3/2000 Caro" -k Return
debe "el 31 de febrero no, el 14 de marzo sí" "[c['n'] for c in a['piezas']['cumples']['lista']]" "['Ana', 'Beto', 'Caro']"
pulsa 144 770; pulsa 577 842; sleep 5; foto 3-andando
echo "fallas: $FALLAS"
