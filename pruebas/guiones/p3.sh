. pruebas/encerrado.sh || exit 1
simulador copiar "primer texto copiado" & sleep .4; simulador copiar "clave-secreta" secreto & sleep .4; simulador copiar "segundo texto copiado" & sleep .4
horyzon mostrar buscador "12*12"; sleep .7; foto g2-cuenta; wtype -k Return; sleep .4
horyzon mostrar copiado; sleep .7; foto h-copiado; wtype -k Escape
ventana org.vinegarhq.Sober "Sober"; sleep 1; niri msg action fullscreen-window; sleep 1
avisar X dialog-information "Aviso durante el juego" "Se guarda sin mostrarse"; sleep .8; foto i-juego
P=$(pgrep -P $QS -x horyzon); medir() { for p in $P $QS $NI; do awk '{print $14+$15}' /proc/$p/stat; done; }; A=($(medir)); sleep 8; B=($(medir))
echo "con juego, 8 s, ms de procesador: motor $(( (B[0]-A[0])*10 )), interfaz $(( (B[1]-A[1])*10 )), niri $(( (B[2]-A[2])*10 ))"
niri msg action fullscreen-window; sleep 1
horyzon mostrar avisos; sleep .8; foto j-avisos; wtype -k Escape
for k in $(seq 15); do horyzon cajon terminal; sleep .12; done; sleep 1.5; echo "cajón apretado 15 veces seguidas: $(niri msg windows | grep -c 'org.gnome.Ptyxis') terminal(es)"
