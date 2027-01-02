# SPDX-License-Identifier: GPL-3.0-only
# Pedidos rotos al socket del motor: tiene que ignorarlos y seguir vivo. No manda los que apagan, cierran o lanzan cosas.
. pruebas/encerrado.sh || exit 1
A=$(motor); echo "motor: $A"
python3 - "$R/horyzon-$N.sock" <<'P'
import glob,json,random,socket,sys,time
azar=random.Random(7)
ordenes='abrir abrirGrupo acomodar agrandar ajustar ancho andar atajos borrar buscar cajon calcular captura cerrar completa copiar copiarImagen deshacer dock enfocar escritorio fichas fijar flotar forzar guardar llevar luz medir miniaturas minimizar mostrar nombrar nota oir ordenar pegar reabrir seguir sinImagen vaciar vista nada'.split()
if not glob.glob('/dev/dri/renderD*'): ordenes.remove('captura') # sin placa, Quickshell no puede copiar la pantalla del niri de prueba (ver ci.yml)
claves='id nombre dato texto maximo ancho alto ids detalle parche kelvin titulo icono ruta lado x y desde hasta'.split()
cosas=[None,True,-1,0,1,2**63,-2**63,2**64-1,1e308,-0.5,'','si','no','x'*5000,'\u0000\u202e🦆','../../../etc/passwd','%s%n','1/0','9'*400,[],[[]],[-1,'a',None],{},{'a':{'b':[1]}},{'id':[]}]
def manda(b,espera=0):
    s=socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.settimeout(5)
    try: s.sendall(b); time.sleep(espera)
    except (BrokenPipeError,ConnectionResetError,TimeoutError): pass
    s.close()
for _ in range(60):
    l=[]
    for _ in range(25):
        o={'hace':azar.choice(ordenes)}
        for k in azar.sample(claves,azar.randint(0,9)): o[k]=azar.choice(cosas)
        l.append(json.dumps(o).encode())
    manda(b'\n'.join(l)+b'\n',.02)
for b in (b'\n'*1000,b'{',b'\xff\xfe\x00'*999+b'\n',b'[]\n"a"\n7\nnull\n',b'{"hace":7}\n{"hace":null}\n{}\n',b'['*200000+b'\n',b'a'*(17<<20)+b'\n'): manda(b,.05)
for _ in range(300): manda(b'')
P
sleep 1.5; FALLAS=0
[ -n "$A" ] && [ "$(motor)" = "$A" ] && echo "bien  el motor sigue vivo después de 1500 pedidos rotos" || { echo "MAL   el motor se cayó: $A -> $(motor)"; FALLAS=1; }
horyzon mostrar buscador; sleep .8; [ "$(niri msg layers | grep -c horyzon-)" -gt 0 ] && echo "bien  y sigue atendiendo" || { echo "MAL   no atiende"; FALLAS=$((FALLAS+1)); }
# Otro motor, con la salida cortada pero la entrada abierta: es lo que pasa si la barra se cae. Tiene que irse solo y sin dejar nada.
python3 - "$R" "$HORYZON_MOTOR" "$PWD/datos/ajustes.json" <<'P' || FALLAS=$((FALLAS+1))
import os,subprocess,sys
r,motor,ajustes=sys.argv[1:]; l,e=os.pipe(); os.close(l)
p=subprocess.Popen([motor,'motor',ajustes],stdin=subprocess.PIPE,stdout=e,env={**os.environ,'WAYLAND_DISPLAY':'cortada','HORYZON_CARPETA':os.path.dirname(os.path.dirname(ajustes))}); os.close(e)
try: fin=p.wait(5)
except subprocess.TimeoutExpired: fin='no terminó'; p.kill()
quedo=[f for f in os.listdir(r) if 'cortada' in f]
print('bien  sin interfaz, el motor se va y limpia' if fin==0 and not quedo else f'MAL   sin interfaz: salida {fin}, dejó {quedo}'); sys.exit(fin!=0 or bool(quedo))
P
grep -oE 'pedido que no entiendo' "$T/interfaz.log" | sort | uniq -c
echo "fallas: $FALLAS"
