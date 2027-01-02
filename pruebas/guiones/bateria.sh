# antes: export DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS; rm -f "$T/pila"; mkfifo "$T/pila"; python3 -I pruebas/bateria_falsa.py "$T/pila" > "$T/upower.log" 2>&1 & sleep .8
# una notebook: se ve cuánto queda, cambia al enchufarla, y avisa una sola vez al bajar de 20, 10 y 5
. pruebas/encerrado.sh || exit 1
pila() { echo "$*" > "$T/pila"; sleep 1.4; }
sleep 2; foto 1-ochenta; horyzon mostrar pieza:bateria; sleep .8; foto 2-menu; wtype -k Escape; sleep .5
pila 55 1 1 4200; horyzon mostrar pieza:bateria; sleep .8; foto 3-cargando; wtype -k Escape
pila 100 4 1 0; foto 4-llena
pila 21 2 0 2400; foto 5-veintiuno; pila 20 2 0 2300; foto 6-avisa; pila 19 2 0 2200; pila 18 2 0 2100; foto 7-no-repite
pila 9 2 0 900; pila 4 2 0 300; foto 8-ultimo; cat "$T/upower.log"
