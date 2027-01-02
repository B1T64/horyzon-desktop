# SPDX-License-Identifier: GPL-3.0-only
# Las piezas nuevas con algo adentro: que guarden lo que se toca, que las opciones del clic derecho cambien y que un valor roto no las rompa.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/piezas.sh
HOY=$(date +%F); AYER=$(date -d yesterday +%F); ANTES=$(date -d '2 days ago' +%F)
CL='"clima":{"nombre":"Buenos Aires","lat":-34.6,"lon":-58.4}'
poner "{$CL,\"sueltas\":[{\"id\":\"relojmundo\",\"x\":0.02,\"y\":0.1},{\"id\":\"relojletras\",\"x\":0.3,\"y\":0.1},{\"id\":\"sol\",\"x\":0.55,\"y\":0.1},{\"id\":\"luna\",\"x\":0.8,\"y\":0.1},{\"id\":\"agua\",\"x\":0.02,\"y\":0.7},{\"id\":\"habitos\",\"x\":0.3,\"y\":0.7}],\"piezas\":{\"agua\":{\"dia\":\"$AYER\",\"van\":7},\"habitos\":{\"lista\":[{\"n\":\"Leer\",\"dias\":[\"$ANTES\",\"$AYER\",\"$HOY\"]},{\"n\":\"Guitarra\",\"dias\":[\"$AYER\"]}]}}}"
pulsa 960 480; foto 1
# Un vaso, y otro clic en el último lo saca. Los de ayer no cuentan.
pulsa 103 721; debe "dos vasos de agua" "a['piezas']['agua']['van']" 2
pulsa 103 721; debe "me arrepentí del segundo" "a['piezas']['agua']['van']" 1
# Hoy, a Guitarra. Y uno nuevo, escribiendo.
pulsa 752 729; debe "guitarra, hoy" "a['piezas']['habitos']['lista'][1]['dias']==['$AYER','$HOY']" True
pulsa 620 766; wtype "entrenar" -k Return; debe "uno nuevo" "[h['n'] for h in a['piezas']['habitos']['lista']]" "['Leer', 'Guitarra', 'entrenar']"
# Las opciones, con el clic derecho: qué se puede elegir, y elegir "Una frase" y "Verde".
pulsa 960 480; sleep .3; pulsa 560 130 der; sleep .5; foto 2-opciones
pulsa 680 221; sleep .5; foto 3-forma; pulsa 680 187; debe "la hora en una frase" "a['piezas']['relojletras']['forma']" frase
sleep .4; foto 4-frase
# Un valor que no existe, otro de otro tipo y una lista que no es lista: cada pieza sigue con lo de fábrica.
poner "{$CL,\"sueltas\":[{\"id\":\"agua\",\"x\":0.1,\"y\":0.3},{\"id\":\"habitos\",\"x\":0.5,\"y\":0.3},{\"id\":\"luna\",\"x\":0.9,\"y\":0.3},{\"id\":\"relojmundo\",\"x\":0.5,\"y\":0.7},{\"id\":\"relojletras\",\"x\":0.1,\"y\":0.7}],\"piezas\":{\"agua\":{\"vasos\":\"muchos\",\"dia\":\"$HOY\",\"van\":\"x\",\"color\":7},\"habitos\":{\"lista\":[3,null,{\"n\":\"Leer\"}]},\"luna\":5,\"relojmundo\":{\"ciudades\":[\"Atlántida\",4,\"Roma\"]},\"relojletras\":[]}}"
foto 5-rotos
poner '{"piezas":3,"barra":{"izquierda":["vista","relojmundo","agua"],"medio":["luna","sol"],"derecha":["habitos","relojletras"]},"sueltas":[]}'
pulsa 102 27; sleep .6; foto 6-barra
echo "fallas: $FALLAS"
