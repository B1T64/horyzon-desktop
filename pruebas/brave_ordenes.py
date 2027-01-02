# SPDX-License-Identifier: GPL-3.0-only
# Abre Brave y le avisa que falta memoria, como hace el sistema: tira los dibujos que tenía guardados.
#   brave_ordenes.py <caño> brave...     Cada renglón que llega por el caño es un aviso: "critical" o "moderate".
import json, os, subprocess, sys, threading
entra, mando = os.pipe(); recibo, sale = os.pipe()
def ordenado():  # Brave lee las órdenes del 3 y contesta por el 4
    os.dup2(entra, 30); os.dup2(sale, 31); os.dup2(30, 3); os.dup2(31, 4)
brave = subprocess.Popen([sys.argv[2], '--remote-debugging-pipe', *sys.argv[3:]], preexec_fn=ordenado, close_fds=False)
respuestas = os.fdopen(recibo, 'rb'); n = 0
def pedir(metodo, sesion=None, **datos):
    global n
    n += 1; os.write(mando, json.dumps({'id': n, 'method': metodo, 'params': datos, **({'sessionId': sesion} if sesion else {})}).encode() + b'\0')
    while True:
        r = b''
        while (c := respuestas.read(1)) != b'\0':
            if not c: sys.exit()
            r += c
        r = json.loads(r)
        if r.get('id') == n: return r
def avisar():
    while True:
        with open(sys.argv[1]) as f:
            for nivel in f:
                for t in pedir('Target.getTargets')['result']['targetInfos']:
                    if t['type'] != 'page': continue
                    s = pedir('Target.attachToTarget', targetId=t['targetId'], flatten=True)['result']['sessionId']
                    r = pedir('Memory.simulatePressureNotification', s, level=nivel.strip())
                    print('aviso de memoria:', r.get('error', {}).get('message', 'recibido'), flush=True)
threading.Thread(target=avisar, daemon=True).start()
sys.exit(brave.wait())
