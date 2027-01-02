# SPDX-License-Identifier: GPL-3.0-only
# Textos que vienen de afuera con una imagen de internet adentro: el escritorio no la tiene que bajar.
. pruebas/encerrado.sh || exit 1
FALLAS=0
python3 -I -u -c "
import http.server
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s): print('pidió', s.path, flush=True); s.send_response(404); s.end_headers()
    def log_message(s, *a): pass
http.server.HTTPServer(('127.0.0.1', 8099), H).serve_forever()" > "$T/web.log" 2>&1 & W=$!; sleep .5
img() { echo "<img src=\"http://127.0.0.1:8099/$1.png\">"; }
python3 -I -c "import urllib.request as u; u.urlopen('http://127.0.0.1:8099/control')" 2> /dev/null # que el servidor de mentira anote
avisar Prog "" "Hola $(img titulo)" "<b>mirá</b> $(img cuerpo) 2 < 3 <im$(img partida)g src=\"http://127.0.0.1:8099/armada.png\">" "['a','$(img boton)']"; sleep 1; foto aviso
ventana prog "$(img ventana)"; sleep .8; mover 960 1060; sleep 1; mover 960 500
horyzon mostrar avisos; sleep .8; horyzon mostrar avisos
horyzon mostrar buscador "$(img buscador)"; sleep 1.5; foto buscador; kill $W
if [ "$(cat "$T/web.log")" = "pidió /control" ]; then echo "bien  no bajó nada"; else echo "MAL   bajó: $(grep -v control "$T/web.log" | sort -u | tr '\n' ' ')"; FALLAS=1; fi
echo "fallas: $FALLAS"
