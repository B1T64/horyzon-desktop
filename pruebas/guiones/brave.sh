# antes: sed -i '0,/^input {/s//input {\n mod-key-nested "Super"\n/' "$T/niri.kdl"
# Un Brave de verdad, con perfil vacío y sin red, por X11 como en la PC: la barra arrastra y los botones andan.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
horyzon acomodar grilla
donde() { python3 -c "
import json,subprocess as s
j=lambda k: json.loads(s.check_output(['niri','msg','-j',k]))
e={w['id']:w for w in j('workspaces')}
# La columna que se ve: los cuadros de niri son una sola de las suyas.
x=lambda w: (w['layout']['tile_pos_in_workspace_view'] or [-1])[0]
col=lambda w: 'f' if w['is_floating'] else str(len({x(v) for v in j('windows') if v['workspace_id']==w['workspace_id'] and not v['is_floating'] and x(v)<=x(w)}))
print(' '.join(('B' if 'rave' in w['app_id'] else w['title'])+':'+('g' if e[w['workspace_id']]['name'] else str(e[w['workspace_id']]['idx']))+'/'+col(w)+'/%dx%d'%tuple(w['layout']['window_size']) for w in sorted(j('windows'),key=lambda w:w['app_id']) if w['workspace_id']))"; }
juntas() { niri msg -j windows | python3 -c "import json,sys; x=[w['layout']['tile_pos_in_workspace_view'] for w in json.load(sys.stdin)]; print('        ', 'las dos a la vista' if all(x) else 'UNA QUEDÓ AFUERA', x)"; }
estados() { DISPLAY=$D xprop -id $(DISPLAY=$D xprop -root _NET_ACTIVE_WINDOW | grep -oE '0x[0-9a-f]+') _NET_WM_STATE; }
rm -rf "$T/perfil"; mkdir -p "$T/perfil/Default"; touch "$T/perfil/First Run"
D=$(grep -oE 'X11 socket: :[0-9]+' "$T/niri.log" | grep -oE ':[0-9]+$'); echo "X11 en $D"
DISPLAY=$D setsid $BRAVE --ozone-platform=x11 --user-data-dir="$T/perfil" --no-first-run --no-default-browser-check --disable-gpu --password-store=basic --proxy-server=127.0.0.1:9 about:blank > "$T/brave.log" 2>&1 & BR=$!
for i in $(seq 60); do donde | grep -q 'B:' && break; sleep .25; done; sleep 1.5; ventana org.gnome.Nautilus N; sleep .9; foto 0-inicio; espero "Brave y otra" "B:1/1/942x* N:1/2/*"
lleva 700 76 1500 600; sleep .5; foto 1-arrastrada; espero "arrastrar Brave por la barra la cambia de lado, sin esconder la otra" "B:1/2/942* N:1/1/942*"; juntas
lleva 1700 76 300 600; sleep .5; foto 2-vuelta; espero "y de vuelta" "B:1/1/942* N:1/2/942*"; juntas
doble() { WAYLAND_DISPLAY=$H simulador mouse 690 70; WAYLAND_DISPLAY=$H simulador mouse $1 $2 izq; sleep .05; WAYLAND_DISPLAY=$H simulador mouse $1 $2 izq; }
doble 700 76; sleep .6; foto 3-agrandada; espero "doble clic en la barra agranda" "B:1/?/19*"; echo "        X11: $(estados)"
doble 700 50; sleep .6; espero "otra vez la achica" "B:1/1/942*"; echo "        X11: $(estados)"
python3 - "$D" <<'Y'
# Lo mismo que manda el botón minimizar de Brave: WM_CHANGE_STATE, iconizar.
import ctypes as c,subprocess,re,sys,os
os.environ['DISPLAY']=sys.argv[1]
w=int(re.search(r'0x[0-9a-f]+',subprocess.check_output(['xprop','-root','_NET_ACTIVE_WINDOW'],text=True))[0],16)
x=c.CDLL('libX11.so.6'); x.XOpenDisplay.restype=c.c_void_p; d=c.c_void_p(x.XOpenDisplay(None)); print('        iconizo',hex(w),x.XIconifyWindow(d,c.c_ulong(w),0)); x.XSync(d,0)
Y
espero "minimizar la guarda" "B:g/* N:1/*"; mover 960 1079; sleep .8; mover 700 1035; sleep .2; foto 4-minimizada
horyzon mostrar buscador; sleep .4; wtype -k Escape; sleep .3; niri msg action focus-workspace 1; horyzon guardar; sleep .1
echo "fallas: $FALLAS"; pkill -f -- "--user-data-dir=$T/perfil"; sleep .6
