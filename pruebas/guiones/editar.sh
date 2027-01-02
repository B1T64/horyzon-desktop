# SPDX-License-Identifier: GPL-3.0-only
# El modo de edición, con el mouse: mover íconos, sacar partes de un menú, mover la barra, agregar del catálogo, quitar y deshacer.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
guardado() { python3 - "$T/config/horyzon/ajustes.json" <<'P'
import json,sys
try: a=json.load(open(sys.argv[1]))
except OSError: a={}
b=a.get('barra') or {}
print(b.get('borde','-'),b.get('lejos','-'),'i:'+','.join(b.get('izquierda',[])),'m:'+','.join(b.get('medio',[])),'d:'+','.join(b.get('derecha',[])),'s:'+','.join(s['id'].split(':')[0]+'@%.2f/%.2f'%(s['x'],s['y'])+('x%g'%s['escala'] if 'escala' in s else '')+('^' if s.get('encima') else '') for s in a.get('sueltas') or []),'k:'+','.join(a.get('fijadas') or []))
P
}
queda() { local g; for i in 1 2 3 4 5 6 7 8; do g=$(guardado); [[ $g == $2 ]] && break; sleep .15; done; if [[ $g == $2 ]]; then echo "bien  $1"; else echo "MAL   $1: $g (esperaba $2)"; FALLAS=$((FALLAS+1)); fi; }
ventana a A; sleep .6
clic 700 500; horyzon mostrar editar; sleep 1; foto 1-entrar
lleva 1710 27 500 300; queda "el parlante, de la barra al escritorio" "*d:musica,cajon,bandeja,sistema,indicadores,*s:relojgrande@*,sonido@0.2*"; foto 2-suelto
lleva 510 312 960 27; queda "y del escritorio al medio de la barra" "*m:*sonido*s:relojgrande@* k:*"
clic 1018 27; sleep .5; foto 3-adentro
lleva 860 122 300 700; queda "una parte del menú, afuera como tarjeta" "*sonido*s:relojgrande@*,volumen@0.*"; foto 4-tarjeta
clic 1018 27; sleep .4; lleva 860 166 1500 27; queda "otra parte, a la barra como ícono" "*d:*salidas*s:relojgrande@*,volumen@0.*"; foto 5-parte-en-barra
lleva 600 27 600 300; queda "la barra más abajo" "arriba 2[89]? *"; foto 6-barra-abajo
lleva 600 300 600 1070; queda "la barra al pie" "abajo 8 *"; sleep .4; foto 7-barra-al-pie
clic 400 300 der; sleep .5; clic 520 423; sleep .4; foto 8-catalogo; wtype -k Escape; sleep .3
clic 400 200 der; sleep .5; wtype "agujas"; sleep .4; foto 9-buscar; wtype -k Return; queda "agregar buscando" "*relojagujas@0.2*"
mover 460 260; sleep .2; simulador rueda -1; queda "la rueda agranda" "*relojagujas@*x1.1*"
A=$(guardado); lleva 460 260 $(python3 -c "print(960, 900)"); foto 10-quitar; queda "soltar en el cesto la quita" "*volumen@0.*k:*"; [[ $(guardado) == *relojagujas* ]] && echo "MAL   sigue el reloj" && FALLAS=$((FALLAS+1))
wtype -M ctrl -k z -m ctrl; queda "Ctrl+Z la devuelve" "*relojagujas@*x1.1*"
wtype -k Escape; sleep .6; foto 11-afuera
espero "Escape sale y la ventana sigue ahí" "A:1*"
echo "fallas: $FALLAS"
