# SPDX-License-Identifier: GPL-3.0-only
# a mano: mide, no dice si está bien
# antes: sonido_propio() { mkdir -p "$T/config/wireplumber/wireplumber.conf.d" "$T/config/pipewire/pipewire.conf.d"; printf 'wireplumber.profiles = { main = { hardware.audio = disabled, hardware.bluetooth = disabled, hardware.video-capture = disabled } }\n' > "$T/config/wireplumber/wireplumber.conf.d/90.conf"; printf 'context.objects = [ { factory = adapter args = { factory.name = support.null-audio-sink node.name = mudo media.class = Audio/Sink object.linger = true audio.position = [ FL FR ] monitor.channel-volumes = true } } ]\n' > "$T/config/pipewire/pipewire.conf.d/90.conf"; unset PULSE_SERVER; pipewire > "$T/pw.log" 2>&1 & sleep .6; wireplumber > "$T/wp.log" 2>&1 & sleep 1.2; }; sonido_propio
# Lo que cuestan las rayas mientras suena música: milisegundos de procesador en 10 s.
. pruebas/encerrado.sh || exit 1
python3 -c "
import wave,struct,random
random.seed(1); f=wave.open('$T/tono.wav','wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(48000)
f.writeframes(b''.join(struct.pack('<h',int(random.uniform(-9000,9000)*(1-(i%24000)/24000))) for i in range(48000*30)))"
gasto() { M=$(pgrep -P $QS -x horyzon); L="$M $(pgrep -P $M -x pw-record) $QS $NI"; for p in $L; do eval "a$p=$(awk '{print $14+$15}' /proc/$p/stat)"; done; sleep 10
  echo "$1: $(for p in $L; do eval "a=\$a$p"; echo -n "$(cat /proc/$p/comm) $(( ($(awk '{print $14+$15}' /proc/$p/stat) - a) * 10 )) ms  "; done)"; }
gasto callado; pw-play "$T/tono.wav" & sleep 1.5; gasto "con música"
