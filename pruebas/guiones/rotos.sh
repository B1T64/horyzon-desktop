# SPDX-License-Identifier: GPL-3.0-only
# Lo guardado que no se puede leer: ni se pierde, ni deja sin escritorio, ni pasa sin que se sepa.
. pruebas/encerrado.sh || exit 1
FALLAS=0
es() { if [[ $2 == $3 ]]; then echo "bien  $1"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
C=$XDG_CONFIG_HOME/horyzon P=$C/ajustes.json S=$XDG_STATE_HOME/horyzon; mkdir -p "$S"
pide() { python3 -c "import os,socket,sys; s=socket.socket(socket.AF_UNIX); s.connect('$R/horyzon-'+os.environ['WAYLAND_DISPLAY']+'.sock'); s.sendall((sys.argv[1]+'\n').encode())" "$1"; sleep .4; }
cambia() { pide '{"hace":"ajustar","parche":{"reabrir":false}}'; }
# Lo abre de nuevo la interfaz, que sigue siendo la misma.
otro() { local a; a=$(motor); kill -9 $a; for i in $(seq 40); do command sleep .2; [ -n "$(motor)" ] && [ "$(motor)" != "$a" ] && break; done; sleep 1; }
anda() { local a; a=$(motor); sleep 1.5; [ -n "$a" ] && [ "$(motor)" = "$a" ] && echo si; }

pide '{"hace":"ajustar","parche":{"mio":"SI"}}'; otro
chmod 000 "$P"; otro; cambia; chmod 600 "$P"; es "sin permiso para leerlos, no se pisan" "$(grep -c SI "$P")" 1
mv "$P" "$T/afuera.json"; ln -s "$T/afuera.json" "$P"; otro; cambia; es "un enlace a otra carpeta sigue siendo un enlace" "$([ -L "$P" ] && grep -c reabrir "$T/afuera.json")" 1
rm "$P"; printf '{"mio":"SI","otro":"NUEVO",}' > "$P"; otro; foto 1-coma; cambia
es "con una coma de más quedan al lado, y siguen los últimos que anduvieron" "$(grep -c NUEVO "$P.roto") $(grep -c SI "$P")" "1 1"
rm -rf "$P"* "$S/uso" "$S/sesion.json"; mkdir "$P" "$S/uso" "$S/sesion.json"; rm -f "$C/niri.kdl"; mkdir "$C/niri.kdl"; otro
es "con carpetas donde iban archivos, el motor anda" "$(anda)" si
rm -rf "$P" "$S/uso" "$S/sesion.json" "$C/niri.kdl"; chmod 000 "$S"; otro; es "sin poder entrar a lo que recuerda, también" "$(anda)" si; chmod 700 "$S"

# pc.kdl lo escribe cada persona, y por un error niri rechazaba todo: abría con lo suyo de fábrica, sin Horyzon.
K=$T/casa; rm -rf "$K"; mkdir -p "$K/.config/niri" "$K/.config/horyzon"; ln -s "$PWD/niri/horyzon.kdl" "$K/.config/niri/config.kdl"; pc=$K/.config/horyzon/pc.kdl NI2=$([ -x bin/niri ] && echo bin/niri || echo niri)
cual() { env -u XDG_CONFIG_HOME -u XDG_STATE_HOME HOME="$K" niri/configuracion "$NI2"; }
sirve() { local c; c=$(cual); [ -n "$c" ] && HOME=$K "$NI2" validate -c "$c" > /dev/null 2>&1 && grep -c 'iniciar\|horyzon-escritorio' "$c"; }
echo 'input { keyboard { xkb { layout "latam"; }; }; }' > "$pc"; es "con pc.kdl bien, niri usa la de siempre" "$(cual)" ""
printf '// uno\n// dos\ninput { keyboard { xkb { layout "latam" }\n' > "$pc"; es "con un error, igual abre Horyzon" "$(sirve)" 1
es "con el último que anduvo, y dice el renglón" "$(grep -c "$K/.local/state/horyzon/pc.kdl" "$R/horyzon-niri.kdl") $(cat "$R/horyzon-pc-mal")" "1 *renglón 3.*último que anduvo*"
otro; foto 2-pc; es "el aviso sale una sola vez" "$([ -e "$R/horyzon-pc-mal" ] && echo queda)" ""
rm -rf "$K/.local"; es "sin uno anterior, también abre" "$(sirve)" 1
echo 'layout { hola' > "$K/.config/horyzon/niri.kdl"; es "con los dos mal, también" "$(sirve)" 1
echo "fallas: $FALLAS"
