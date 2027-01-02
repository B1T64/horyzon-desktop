# SPDX-License-Identifier: GPL-3.0-only
# Un sonido de mentira, solo para la prueba: dos parlantes y un micrófono que no existen, y un programa que suena en silencio. No toca la placa de sonido.
. pruebas/encerrado.sh || exit 1
unset PULSE_SERVER; rm -rf "$T/estado/wireplumber"; mkdir -p "$T/pw/wireplumber/wireplumber.conf.d"
cat > "$T/pw/wireplumber/wireplumber.conf.d/sin-placas.conf" <<'C'
wireplumber.profiles = { main = { monitor.alsa = disabled, monitor.alsa-midi = disabled, monitor.bluez = disabled, monitor.bluez-midi = disabled, monitor.v4l2 = disabled, monitor.libcamera = disabled } }
C
mkdir -p "$T/pw/pipewire/pipewire.conf.d"
falso() { echo "{ factory = adapter args = { factory.name = support.null-audio-sink node.name = $1 node.description = \"$2\" media.class = $3 audio.position = [ FL FR ] object.linger = true } }"; }
{ echo 'context.objects = ['; falso parlantes Parlantes Audio/Sink; falso auriculares Auriculares Audio/Sink; falso micro Micro Audio/Source; falso camara Camara Audio/Source; echo ']'; } > "$T/pw/pipewire/pipewire.conf.d/falso.conf"
XDG_CONFIG_HOME=$T/pw pipewire > "$T/pw.log" 2>&1 & PW=$!; sleep .4
XDG_CONFIG_HOME=$T/pw wireplumber > "$T/wp.log" 2>&1 & WP=$!; sleep .8
python3 -c "import wave; w=wave.open('$T/silencio.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000); w.writeframes(bytes(48000*4*60))"
pw-play -P '{ application.name = "Un juego" }' "$T/silencio.wav" > "$T/play.log" 2>&1 & PL=$!; sleep .4
