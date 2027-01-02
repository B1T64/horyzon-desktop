# motor: hyprland
# antes: for p in brave-browser:Network steam:Game code:Graphics org.gnome.Ptyxis:TerminalEmulator; do n=${p%:*}; printf '[Desktop Entry]\nType=Application\nName=%s\nIcon=calculator\nCategories=%s;\nExec=foot -a %s -T %s sleep 90\n' $n ${p#*:} $n $n > "$T/datos/applications/$n.desktop"; done
# Acomodar en Hyprland: cuadros parejos solos, las cinco formas, anchos, arrastrar, ordenar por tipo, el cajón y una ventana que no acepta ser chica.
. pruebas/encerrado.sh || exit 1
. pruebas/hyprland.sh
igual "errores de configuración" "$(hyprctl configerrors | tr -d '\n')" ""
# Los que no llevan nombre: 2, 3 y 4 de cada grupo (los cuenta el 1) y las teclas de sonido.
igual "los demás atajos tienen nombre para la ayuda" "$(hyprctl binds -j | python3 -c "import json,sys; print(*[b['key'] for b in json.load(sys.stdin) if not b['has_description']])")" "2 3 4 2 3 4 XF86*"
ventana brave-browser A; quedo "una sola" "A:2/1890x1004@15,61 | A | 2"
ventana steam B; quedo "dos" "A:2/936x1004@15,61 B:2/936x1004@969,61 | B | 2"
ventana code C; quedo "tres, sin espiral" "A:2/936x1004@15,61 B:2/936x493@969,61 C:2/936x493@969,572 | C | 2"
ventana org.gnome.Ptyxis D; quedo "cuatro" "A:2/936x493@15,61 B:2/936x493@15,572 C:2/936x493@969,61 D:2/936x493@969,572 | D | 2"
C4="A:2/936x493@15,61 B:2/936x493@15,572 C:2/936x493@969,61 D:2/936x493@969,572"
raton 400 300; raton 450 320; sleep .4; quedo "pasar el mouse por encima no cambia el foco" "$C4 | D | 2"; raton 450 320 izq; quedo "un clic sí" "$C4 | A | 2"; foco D
horyzon mostrar acomodar; sleep .8; raton 67 400 izq; quedo "al lado, con el botón del panel" "A:2/462x1004@15,61 B:2/456x1004@495,61 C:2/456x1004@969,61 D:2/462x1004@1443,61 | D | 2"
foco B; horyzon acomodar principal; quedo "una grande: la que estabas usando" "A:2/746x325@1159,61 B:2/1126x1004@15,61 C:2/746x318@1159,404 D:2/746x325@1159,740 | B | 2"
horyzon acomodar pestanas; quedo "pestañas" "A:2t/1890x97?@15,8? B:2t/1890x97?@15,8? C:2t/1890x97?@15,8? D:2t/1890x97?@15,8? | B | 2"; foto 1-pestanas
horyzon acomodar espiral; quedo "espiral, solo si se elige" "A:2/936x493@969,61 B:2/936x1004@15,61 C:2/456x493@969,572 D:2/462x493@1443,572 | B | 2"
super -k o; quedo "Windows+O: cuadros" "A:2/936x493@15,572 B:2/936x493@15,61 C:2/936x493@969,61 D:2/936x493@969,572 | B | 2"
pide "{\"hace\":\"ancho\",\"id\":$(cual B),\"dato\":33.3333}"; quedo "un tercio" "A:2/620x493@15,572 B:2/620x493@15,61 C:2/1252x493@653,61 D:2/1252x493@653,572 | B | 2"
raton 147 26 der; sleep .8; foto 3-cerrar; raton 363 214 izq; quedo "al cerrar otra (clic derecho en su ícono) se mantiene el ancho" "A:2/1252x493@653,61 B:2/620x1004@15,61 C:2/1252x493@653,572 | ? | 2"
ventana org.gnome.Ptyxis D; quedo "y al abrir también" "A:2/620x493@15,572 B:2/620x493@15,61 C:2/1252x493@653,61 D:2/1252x493@653,572 | D | 2"
super -M shift -k a -m shift; quedo "acercarse" "* D:2/1890x1004@15,61 | D | 2"; super -M shift -k a -m shift; quedo "y volver" "* D:2/1252x493@653,572 | D | 2"
horyzon acomodar grilla; sleep .3; lleva 200 200 1500 950; quedo "arrastrarla la deja donde la soltaste" "A:2/936x493@15,61 B:2/936x493@969,572 C:2/936x493@15,572 D:2/936x493@969,61 | B | 2"
horyzon mostrar notas; sleep .5; ventana foot E; sleep .5; horyzon mostrar notas; quedo "con un panel abierto espera" "A:2/620x1004@15,61 * E:2/620x493@1285,572 | * | 2"
foco E; hyprctl -q dispatch killactive; sleep .3
super -M shift -k o -m shift; quedo "ordenar por tipo" "A:[2-5]/1890* B:[2-5]/1890* C:[2-5]/1890* D:[2-5]/1890* | * | *"
igual "cada una en su grupo" "$(donde | grep -oE ':[0-9]+/' | sort -u | wc -l)" 4
horyzon deshacer; quedo "dejar como estaba" "A:2/936* B:2/936* C:2/936* D:2/936* | * | *"
hyprctl -q dispatch workspace 2; sleep .2; pide '{"hace":"andar","dato":"grupoSiguiente"}'; quedo "al grupo que sigue" "* | 3"; pide '{"hace":"andar","dato":"grupoSiguiente"}'; sleep .4; quedo "vacío: no sigue de largo" "* | 3"
# Como Modrinth: pide 1100 de ancho como mínimo.
printf 'import Quickshell\nimport QtQuick\nFloatingWindow { title: "M"; minimumSize: Qt.size(1100, 700); implicitWidth: 1100; implicitHeight: 700; color: "#2d6a4f" }\n' > "$T/m.qml"
env $(tr '\0' '\n' < /proc/$QS/environ | grep '^LD_LIBRARY_PATH=') "$(readlink /proc/$QS/exe)" -p "$T/m.qml" > "$T/m.log" 2>&1 & MQ=$!
quedo "la que no quiere ser chica, sola" "* M:3/1890x1004@15,61 | M | 3"; for x in X Y Z; do ventana foot $x; sleep .4; done
quedo "no empuja a las otras afuera" "* M:3/936x493@15,61 X:3/936x493@15,572 Y:3/936x493@969,61 Z:3/936x493@969,572 | Z | 3"; foto 2-minimo; kill $MQ
hyprctl -q dispatch workspace 4; ventana org.gnome.Nautilus N; sleep .6
horyzon cajon discord; quedo "baja el cajón" "*Discord:4f/1190x819@365,60* | 4"; horyzon cajon discord; quedo "se esconde" "*Discord:special:cajonf/* | N | 4"
horyzon cajon discord; quedo "vuelve" "*Discord:4f/1190x819@365,60* | 4"; horyzon guardar; quedo "guardar la enfocada" "*Discord:special:cajonf/* | 4"
echo "fallas: $FALLAS"
