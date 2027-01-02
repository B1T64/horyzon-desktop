# SPDX-License-Identifier: GPL-3.0-only
# Las herramientas y los adornos del editor: que calculen bien, que guarden y que lo escrito quede.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/piezas.sh
CL='"clima":{"nombre":"Buenos Aires","lat":-34.6,"lon":-58.4}'
poner "{$CL,\"sueltas\":[{\"id\":\"calculadora\",\"x\":0.02,\"y\":0.1},{\"id\":\"conversor\",\"x\":0.22,\"y\":0.1},{\"id\":\"dividir\",\"x\":0.45,\"y\":0.1},{\"id\":\"contador:1\",\"x\":0.65,\"y\":0.1},{\"id\":\"clave\",\"x\":0.9,\"y\":0.1},{\"id\":\"dados\",\"x\":0.22,\"y\":0.75},{\"id\":\"moneda\",\"x\":0.45,\"y\":0.75},{\"id\":\"sorteo\",\"x\":0.65,\"y\":0.75}],\"piezas\":{\"contador:1\":{\"va\":1233,\"nombre\":\"Vueltas\"},\"sorteo\":{\"nombres\":\"Ana, Beto, Caro\"}}}"
pulsa 960 480; foto 1-herramientas
pulsa 1212 212; debe "el contador suma" "a['piezas']['contador:1']['va']" 1234
rapido 1212 212; debe "dos clics seguidos suman dos" "a['piezas']['contador:1']['va']" 1236
pulsa 443 121; debe "pasar medidas: peso" "a['piezas']['conversor']['clase']" Peso
rapido 85 326; wtype -M ctrl -k a -k c -m ctrl; copiado "la tecla 1 dos veces rápido" 11; pulsa 85 200
# El punto: con tres cifras atrás son miles, y si no, centavos. Entre dos, con 10 de propina y redondeado para arriba.
for c in "12.50 \$7" "12.500 \$6.875" "1.234,50 \$679"; do pulsa 870 130; wtype -M ctrl -k a -m ctrl "${c% *}"; sleep .4; pulsa 840 244; copiado "dividir ${c% *}" "${c#* }"; done; pulsa 870 130; wtype -M ctrl -k a -m ctrl -k Delete
# 7 x 8 con los botones y 25% con el teclado; el resultado se ve en la foto.
pulsa 85 242; pulsa 259 242; pulsa 142 242; pulsa 259 368; sleep .3; wtype "+10"; sleep .4
pulsa 870 130; wtype "4500+3200"; pulsa 902 207
# La contraseña se copia marcada como secreta, y Horyzon no la guarda entre lo copiado.
pulsa 1500 168; sleep .4; C=$(simulador pegar); [ ${#C} = 16 ] && [[ $(simulador tipos) == *passwordManagerHint* ]] && echo "bien  la contraseña se copia, marcada como secreta" || { echo "MAL   la contraseña: ${#C} letras, $(simulador tipos)"; FALLAS=$((FALLAS+1)); }
pulsa 471 765; pulsa 873 740; pulsa 1202 800; sleep 1.6; foto 1-usadas
horyzon mostrar copiado; sleep .6; foto 1-copiado; wtype -k Escape
poner "{$CL,\"sueltas\":[{\"id\":\"etiqueta:1\",\"x\":0.05,\"y\":0.1},{\"id\":\"frase\",\"x\":0.5,\"y\":0.1},{\"id\":\"planta:1\",\"x\":0.05,\"y\":0.8},{\"id\":\"planta:2\",\"x\":0.25,\"y\":0.8},{\"id\":\"planta:3\",\"x\":0.42,\"y\":0.8},{\"id\":\"estrellas\",\"x\":0.65,\"y\":0.8},{\"id\":\"planta:4\",\"x\":0.8,\"y\":0.2},{\"id\":\"pendulo\",\"x\":0.95,\"y\":0.8}],\"piezas\":{\"etiqueta:1\":{\"texto\":\"Trabajo\"},\"planta:1\":{\"desde\":\"$(date -d '60 days ago' +%F)\",\"semilla\":5},\"planta:2\":{\"desde\":\"$(date -d '40 days ago' +%F)\",\"semilla\":8,\"clase\":\"flores\"},\"planta:3\":{\"desde\":\"$(date -d '9 days ago' +%F)\",\"semilla\":5}}}"
foto 2-adornos
debe "una planta nueva anota su día" "a['piezas']['planta:4']['desde'], sorted(a['piezas'])" "('$(date +%F)', ['etiqueta:1', 'planta:1', 'planta:2', 'planta:3', 'planta:4'])"
pulsa 170 138; wtype -k End " y estudio"; debe "el texto se guarda solo" "a['piezas']['etiqueta:1']['texto']" "Trabajo y estudio"
pulsa 1700 780; sleep 3; foto 2-pendulo
echo "fallas: $FALLAS"
