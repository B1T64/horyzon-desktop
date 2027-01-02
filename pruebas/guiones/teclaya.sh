# SPDX-License-Identifier: GPL-3.0-only
# Una tecla apretada apenas aparece un panel, con la PC ocupada, no se pierde. La interfaz avanza de a pasitos hasta que niri le da el teclado
# (la ventana de atrás lo pierde): ahí se aprieta, y el aviso de que tiene el teclado y la tecla le llegan juntos.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
. pruebas/volver.sh
encima() { capas | grep -cwE 'buscador|copiado|sonido|control|sistema|sesion'; }
ventana a A; espero "con una ventana atrás" "A:1\* | 1 *"
justo() { python3 - "$(interfaz)" "$NIRI_SOCKET" <<'P'
import json,os,signal,socket,sys,time
q=int(sys.argv[1]); s=socket.socket(socket.AF_UNIX); s.connect(sys.argv[2]); f=s.makefile('rw')
def atras():
    f.write('"Windows"\n'); f.flush(); return any(w['is_focused'] for w in json.loads(f.readline())['Ok']['Windows'])
for i in range(3000):
    os.kill(q,signal.SIGSTOP)
    if not atras(): sys.exit(0)
    os.kill(q,signal.SIGCONT); time.sleep(.002)
sys.exit(1)
P
}
for p in buscador copiado sonido control sistema sesion; do mal=0
  for i in 1 2 3; do
    horyzon mostrar $p & justo || { echo "MAL   $p no abrió"; FALLAS=$((FALLAS+1)); }
    wtype -k Escape; command sleep .1; kill -CONT "$(interfaz)"
    for j in $(seq 30); do [ "$(encima)" = 0 ] && break; command sleep .1; done
    [ "$(encima)" = 0 ] || { mal=$((mal+1)); wtype -k Escape; sleep .6; }
    espero "$p cerrado" "A:1\* | 1 *" | grep MAL
  done
  if [ $mal = 0 ]; then echo "bien  $p: Escape apenas abre"; else echo "MAL   $p: $mal de 3 Escapes perdidos"; FALLAS=$((FALLAS+1)); fi
done
echo "fallas: $FALLAS"
