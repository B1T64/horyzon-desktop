# SPDX-License-Identifier: GPL-3.0-only
# Para los guiones de dos monitores: uno de 1920x1080 y a su derecha otro de 1920x1280 al 150 % (se ve de 1280x853).
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
simulador quieto > /dev/null 2>&1 & # acá el mouse y el teclado entran directo: uno queda siempre conectado, y al irse el otro no suelta las teclas
si() { if [[ $2 == $3 ]]; then echo "bien  $1"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
hasta() { local i d; for i in $(seq 40); do d=$(eval "$2"); [[ $d == $3 ]] && break; sleep .15; done; si "$1" "$d" "$3"; }
foto() { timeout 5 grim ${2:+-o $2} "$T/$1.png"; }
lleva() { simulador mouse $(($1-9)) $(($2-9)); sleep .1; simulador arrastrar "$@"; }
# En qué monitores hay una capa que se llame así.
capa() { niri msg -j layers | python3 -c "import json,sys; print(*sorted({c['output'][-1] for c in json.load(sys.stdin) if c['namespace']==sys.argv[1]}))" "$1"; }
# Ventanas de cada monitor: "1:AB 2:C". Un "!" si alguna no entra entera en el suyo o pisa a otra.
reparto() { python3 -c "
import json,subprocess as s
j=lambda k: json.loads(s.check_output(['niri','msg','-j',k]))
e={w['id']:w for w in j('workspaces')}; o={k:v['logical'] for k,v in j('outputs').items() if v['logical']}; r=[]
for n in sorted(o):
    v=[w for w in j('windows') if e[w['workspace_id']]['output']==n and e[w['workspace_id']]['is_active']]; c=[]; mal=''
    for w in v:
        l=w['layout']; p=l['tile_pos_in_workspace_view']
        if not p: mal='!'; continue
        a,b=p; x,y=l['tile_size']
        if a<-1 or b<-1 or a+x>o[n]['width']+1 or b+y>o[n]['height']+1: mal='!'
        if any(a<c2+x2-1 and c2<a+x-1 and b<d2+y2-1 and d2<b+y-1 for c2,d2,x2,y2 in c): mal='!'
        c.append((a,b,x,y))
    r.append(n[-1]+':'+''.join(sorted(w['title'] for w in v))+mal)
print(*r)"; }
orden() { echo "$*" > "$T/monitores"; }
