# antes: sonido_propio() { mkdir -p "$T/config/wireplumber/wireplumber.conf.d" "$T/config/pipewire/pipewire.conf.d"; printf 'wireplumber.profiles = { main = { hardware.audio = disabled, hardware.bluetooth = disabled, hardware.video-capture = disabled } }\n' > "$T/config/wireplumber/wireplumber.conf.d/90.conf"; printf 'context.objects = [ { factory = adapter args = { factory.name = support.null-audio-sink node.name = mudo media.class = Audio/Sink object.linger = true audio.position = [ FL FR ] monitor.channel-volumes = true } } ]\n' > "$T/config/pipewire/pipewire.conf.d/90.conf"; unset PULSE_SERVER; pipewire > "$T/pw.log" 2>&1 & sleep .6; wireplumber > "$T/wp.log" 2>&1 & sleep 1.2; }; sonido_propio
# Sonido de mentira en un PipeWire propio, que termina en un parlante que no existe.
. pruebas/encerrado.sh || exit 1
python3 -c "
import wave,struct,math,random
f=wave.open('$T/tono.wav','wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(48000); random.seed(1)
f.writeframes(b''.join(struct.pack('<h',int(9000*(math.sin(i*.0105)*(1-(i%24000)/24000)+.5*math.sin(i*.058)+.35*math.sin(i*.26)+.25*random.uniform(-1,1)))) for i in range(48000*14)))"
echo "parlante: $(wpctl status 2>/dev/null | grep -c mudo)"
oye() { pgrep -fc 'node.name=horyzon-rayas'; }
echo "sin sonido, escucha: $(oye) (tiene que dar 0)"
pw-play "$T/tono.wav" & P=$!; sleep 2; foto 0-suena; echo "con sonido, escucha: $(oye) (1)"
horyzon mostrar musica; sleep 1; foto 1-panel-vacio; wtype -k Escape
foot -F -a steam_app_1 -T Juego sleep 4 >/dev/null 2>&1 & sleep 2; echo "jugando, escucha: $(oye) (0)"; sleep 3; echo "al volver, escucha: $(oye) (1)"
kill $P; sleep 2.5; foto 2-callado; echo "callado, escucha: $(oye) (0)"
