# SPDX-License-Identifier: GPL-3.0-only
# Instalar y actualizar con obtener.sh cuando algo sale mal: cortes, una versión que no compila, otro contenido en el origen. Con un proyecto y un sudo de mentira: no instala nada.
FALLAS=0
es() { if [[ $2 == "$3" ]]; then echo "bien  $1: $2"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
F=$T/obtener; rm -rf "$F"; mkdir -p "$F/bin" "$F/casa" "$F/origen/datos"; O=$F/origen D=$F/casa/.local/share/horyzon-desktop
printf '#!/bin/sh\necho "$@" >> "%s/sudo.log"\n' "$F" > "$F/bin/sudo"; chmod +x "$F/bin/sudo"
g() { git -C "$O" -c user.name=prueba -c user.email=prueba@example.invalid "$@"; }
publicar() { echo "$1" > "$O/version"; g add -A; g commit -qm "$1"; }
obtener() { env HOME="$F/casa" PATH="$F/bin:$PATH" HORYZON_ORIGEN="$O" GIT_CONFIG_GLOBAL=/dev/null bash "$@" > "$F/salida.txt" 2>&1; tail -1 "$F/salida.txt"; }
quedo() { echo "código $(cat "$D/version" 2>/dev/null), programa $(cat "$D/bin/horyzon" 2>/dev/null)"; }
printf '#!/bin/sh\ncd "$(dirname "$0")"; [ ! -e roto ] || { echo no compila; echo ERROR; exit 1; }\nmkdir -p bin; cp version bin/horyzon; echo LISTO\n' > "$O/construir.sh"
printf '#!/bin/sh\necho LISTO\n' > "$O/instalar.sh"; chmod +x "$O"/*.sh; echo nada > "$O/datos/paquetes.txt"; echo bin > "$O/.gitignore"; echo de fábrica > "$O/retocado"; cp obtener.sh "$O/"
g init -q -b main; publicar 1

# El guion llega cortado en cualquier lado: no hace nada.
largo=$(($(wc -c < obtener.sh) - $(tail -1 obtener.sh | wc -c)))
for n in $(seq 1 97 $largo) $(seq $((largo - 3)) $((largo + 7))); do head -c "$n" obtener.sh | env HOME="$F/casa" PATH="$F/bin:$PATH" HORYZON_ORIGEN="$O" bash > /dev/null 2>&1; done
es "el guion cortado no hace nada" "$(cat "$F/sudo.log" 2>/dev/null | wc -l) $(ls -A "$F/casa" | wc -l)" "0 0"

mv "$O" "$O.lejos"; es "sin conexión, avisa" "$(obtener obtener.sh)" ERROR; mv "$O.lejos" "$O"
mkdir -p "$D"; git init -q "$D" # lo que queda si se corta la luz mientras baja
es "después de un corte se puede repetir" "$(obtener obtener.sh) $(quedo)" "LISTO código 1, programa 1"
[ -e "$D/version" ] || { rm -rf "$D"; obtener obtener.sh > /dev/null; }
echo mío > "$D/retocado"
touch "$O/roto"; publicar 2; es "una versión que no compila" "$(obtener obtener.sh)" ERROR; es "y queda la que andaba" "$(quedo)" "código 1, programa 1"
git -C "$D" pull -q origin HEAD; git -C "$D" update-ref refs/horyzon/tenida HEAD~1 # cortada a la fuerza, con el código nuevo ya puesto
es "si además se cortó la luz, también" "$(obtener obtener.sh) $(quedo)" "ERROR código 1, programa 1"
rm "$O/roto"; publicar 3; es "la siguiente entra" "$(obtener obtener.sh) $(quedo)" "LISTO código 3, programa 3"
es "volver a la anterior, sin conexión" "$(mv "$O" "$O.lejos"; obtener "$D/obtener.sh" volver; mv "$O.lejos" "$O") $(quedo)" "LISTO código 1, programa 1"
es "y otra vez a la nueva" "$(obtener obtener.sh) $(quedo)" "LISTO código 3, programa 3"
es "no deja marcas" "$(git -C "$D" for-each-ref --format='%(refname)' refs/horyzon)" refs/horyzon/anterior
es "lo que cambiaste a mano sigue" "$(cat "$D/retocado")" mío
g checkout -q --orphan otra; publicar 9; g branch -qM otra main; es "si el origen ya no es el mismo, no lo toma" "$(obtener obtener.sh) $(quedo)" "ERROR código 3, programa 3"
git clone -q --depth 1 "file://$O" "$F/corto"; rm -rf "$D"; O=$F/corto; es "desde una copia recortada, como en la CI" "$(obtener obtener.sh) $(quedo)" "LISTO código 9, programa 9"
echo "fallas: $FALLAS"
