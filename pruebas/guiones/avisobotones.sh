# SPDX-License-Identifier: GPL-3.0-only
# Un aviso con varios botones, o con uno de texto larguísimo: entran todos y el último se puede tocar.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
es() { if [[ $2 == $3 ]]; then echo "bien  $1: $2"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
: > "$T/tocados.txt"; stdbuf -oL gdbus monitor --session --dest org.freedesktop.Notifications >> "$T/tocados.txt" 2>&1 & G=$!
# El último botón queda en el segundo renglón.
ultimo() { : > "$T/tocados.txt"; avisar Prueba dialog-information "$1" "Con varios botones" "$2"; sleep 1.5; foto "$1"; pulsa 1625 157; sleep 1; grep -aoE "ActionInvoked.*'[a-z]+'" "$T/tocados.txt" | grep -oE "'[a-z]+'" | head -1; horyzon mostrar avisos; sleep .6; horyzon mostrar nada; sleep .6; }
es "tres botones" "$(ultimo tres "['a','Atender con la cámara','b','Atender sin la cámara','c','Rechazar y mandar un mensaje']")" "'c'"
es "uno larguísimo" "$(ultimo largo "['a','$(printf 'Un botón que no termina nunca %.0s' 1 2 3 4)','b','Rechazar']")" "'b'"
q=$(grep -aoE 'Aviso.qml.*(Reference|Type)Error.*' "$T/interfaz.log" | head -1); es "sin quejas" "${q:-ninguna}" ninguna
kill $G; echo "fallas: $FALLAS"
