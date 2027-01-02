# SPDX-License-Identifier: GPL-3.0-only
# antes: . pruebas/sonido.sh
# Las rayas de la barra no cortan el sonido: suena una nota pareja en un parlante de mentira mientras las rayas se prenden y se apagan, y se busca cualquier salto en lo que salió.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
si() { if [[ $2 == $3 ]]; then echo "bien  $1: $2"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
python3 -c "
import wave,math,array
w=wave.open('$T/nota.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(48000)
w.writeframes(array.array('h',(int(9000*math.sin(2*math.pi*440*i/48000)) for i in range(48000*40))).tobytes())"
trozo() { pw-top -b -n 2 2>/dev/null | awk '$NF=="parlantes"{q=$3} END{print q}'; } # de a cuántas muestras trabaja el sonido
oyen() { local i n; for i in $(seq 30); do n=$(pgrep -fc 'node.name=horyzon-rayas'); [ "$n" = "$1" ] && break; sleep .15; done; echo "$n"; }
pw-play --latency 1024 "$T/nota.wav" & P=$!
pw-record --target parlantes -P '{ stream.capture.sink=true }' --rate 48000 --channels 1 --format s16 "$T/salio.wav" > /dev/null & G=$!
# Recién abierto, el parlante arranca con su ritmo y toma el de la nota enseguida: se espera una sola vez. Si cambia después, falla.
for i in $(seq 20); do [ "$(trozo)" = 1024 ] && break; sleep .1; done
for i in 1 2 3 4; do
  si "con sonido, las rayas escuchan" "$(oyen 1)" 1; si "y no cambian el ritmo del que suena" "$(trozo)" 1024; sleep 1
  foot -F -a video -T V sleep 60 > /dev/null 2>&1 & V=$!; si "con algo a pantalla completa dejan de escuchar" "$(oyen 0)" 0; si "sin cambiar el ritmo" "$(trozo)" 1024; kill $V
done
sleep .5; kill -INT $G; wait $G; kill $P
# En una onda pareja cada muestra sale de las dos anteriores: donde no da, hubo un corte.
si "saltos en lo que se escuchó" "$(python3 - "$T/salio.wav" <<'P'
import array, math, sys, wave
w = wave.open(sys.argv[1]); s = array.array('h', w.readframes(w.getnframes())); k = 2 * math.cos(2 * math.pi * 440 / 48000)
i = next(i for i, x in enumerate(s) if abs(x) > 500); s = s[i + 4800:-4800]
malas = [i for i in range(1, len(s) - 1) if abs(s[i + 1] - k * s[i] + s[i - 1]) > 60]
print(sum(b - a > 480 for a, b in zip([-999] + malas, malas)), "en", len(s) // 48000, "segundos", [round(i / 48000, 2) for i in malas[:6]] or "")
P
)" "0 en *"
echo "fallas: $FALLAS"; kill $PL $WP $PW
