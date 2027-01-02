# SPDX-License-Identifier: GPL-3.0-only
# Todas las piezas del catálogo a la vez: sueltas en el escritorio y puestas en la barra. Si alguna no carga, la interfaz lo dice al final.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
poner() { python3 - "$T/config/horyzon/ajustes.json" "$1" "$2" <<'P'
import json,os,re,sys
f,donde,parte=sys.argv[1],sys.argv[2],int(sys.argv[3])
de='interfaz/servicios/'
s=''.join(open(de+'catalogo/'+c+'.qml').read() for c in re.findall(r'(Cosas\w+) \{\}',open(de+'Catalogo.qml').read()))
ids=re.findall(r'^        ([a-zA-Z]+): \{ c: "',s,re.M)
if dos:=sorted({i for i in ids if ids.count(i)>1}): print('MAL   nombres repetidos en el catálogo:',dos)
solo=lambda k: {i for i in ids if re.search(r'^        %s: .*\b%s: true'%(i,k),s,re.M)}
# "dolar" sale a internet; las pruebas no.
va=[i for i in ids if i not in solo('soloBarra' if donde=='sueltas' else 'soloSuelta')|{'dolar'}]
va=va[parte*42:(parte+1)*42] if donde=='sueltas' else va
a=json.load(open(f)) if os.path.exists(f) else {}
if donde=='sueltas':
    a['sueltas']=[{'id':i,'x':round((n%7)/6.4,3),'y':round(.05+(n//7)/6.2,3)} for n,i in enumerate(va)]
else:
    t=len(va)//3; a['sueltas']=[]; a['barra']={'izquierda':va[:t],'medio':va[t:2*t],'derecha':va[2*t:]}
print(len(va),'piezas en',donde); os.makedirs(os.path.dirname(f),exist_ok=True); json.dump(a,open(f,'w'))
P
kill $(interfaz); sleep 3.5; }
poner sueltas 0; foto 1-sueltas
poner sueltas 1; foto 2-sueltas
clic 200 429; wtype "comprar pan"; wtype -k Return; sleep .6; foto 3-crece
poner barra 0; foto 4-barra
