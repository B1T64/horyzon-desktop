# SPDX-License-Identifier: GPL-3.0-only
# Pedidos con miles de niveles, uno adentro del otro: el motor los saltea y sigue.
. pruebas/encerrado.sh || exit 1
FALLAS=0; antes=$(motor)
python3 -I - "$R/horyzon-$N.sock" <<'P'
import socket, sys, time
n = 200000
for t in ('{"hace":"nota","titulo":' + "[" * n + "]" * n + ',"texto":"","icono":""}', '{"hace":"ajustar","parche":' + '{"a":' * n + "1" + "}" * n + "}"):
    s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.sendall(t.encode() + b"\n"); time.sleep(1); s.close()
P
if [ -n "$antes" ] && [ "$(motor)" = "$antes" ]; then echo "bien  el motor sigue siendo el mismo"; else echo "MAL   el motor se cayó ($antes, ahora $(motor))"; FALLAS=1; fi
echo "fallas: $FALLAS"
