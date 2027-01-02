# antes: sonido_propio() { mkdir -p "$T/config/wireplumber/wireplumber.conf.d" "$T/config/pipewire/pipewire.conf.d"; printf 'wireplumber.profiles = { main = { hardware.audio = disabled, hardware.bluetooth = disabled, hardware.video-capture = disabled } }\n' > "$T/config/wireplumber/wireplumber.conf.d/90.conf"; printf 'context.objects = [ { factory = adapter args = { factory.name = support.null-audio-sink node.name = mudo media.class = Audio/Sink object.linger = true audio.position = [ FL FR ] monitor.channel-volumes = true } } ]\n' > "$T/config/pipewire/pipewire.conf.d/90.conf"; unset PULSE_SERVER; pipewire > "$T/pw.log" 2>&1 & sleep .6; wireplumber > "$T/wp.log" 2>&1 & sleep 1.2; }; sonido_propio
# antes: PUERTO=$((18000+$$%2000)); export HORYZON_RED=http://127.0.0.1:$PUERTO; python3 pruebas/musica_falsa.py $PUERTO > "$T/musica.log" 2>&1 &
# Foto de las novedades: rayas y panel de música con un reproductor y un sonido de mentira.
. pruebas/encerrado.sh || exit 1
python3 -c "
import wave,struct,random,math
random.seed(3); f=wave.open('$T/tono.wav','wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(48000)
n=[60,130,280,520,900,1500,2600,4200,6500,9000]
f.writeframes(b''.join(struct.pack('<h',int(sum(5200/(k+1.4)**.75*abs(math.sin(i/9000*(k+1.3)))*math.sin(2*math.pi*h*i/48000) for k,h in enumerate(n))/2.2)) for i in range(48000*7)))"
pw-play "$T/tono.wav" & sleep 1.2; horyzon mostrar musica; sleep 1.2; foto 0; sleep .4; foto 1
