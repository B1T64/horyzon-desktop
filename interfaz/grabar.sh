#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# grabar.sh CARPETA SONIDO ["X,Y ANCHOxALTO"] — graba hasta recibir INT. La primera línea que escribe es el archivo.
d=${1:-$(xdg-user-dir VIDEOS)}; mkdir -p "$d" || exit 1
f="$d/Grabación $(date '+%Y-%m-%d %H-%M-%S').mp4"; echo "$f"
# iniciar lee este número: si la interfaz se cae, corta la grabación en vez de dejarla corriendo sin que se vea.
yo=$XDG_RUNTIME_DIR/horyzon-grabando-$WAYLAND_DISPLAY; echo $$ > "$yo"; trap 'rm -f "$yo"' EXIT
sonido=$2; zona=$3; fin=0; h=; trap 'fin=1; [ -n "$h" ] && kill -INT $h 2>/dev/null' INT TERM
grabar() {
  # Un programa lanzado con "&" desde sh ignora INT; hay que devolvérselo para que cierre bien el archivo.
  env --default-signal=INT wf-recorder -y "$@" ${zona:+-g "$zona"} ${sonido:+"--audio=$sonido.monitor"} -f "$f" >/dev/null 2>&1 & h=$!
  # El archivo aparece con el primer cuadro. Si en 3 segundos no está, esta forma no sirve acá.
  i=0; while [ $i -lt 30 ] && [ ! -e "$f" ] && [ $fin = 0 ] && kill -0 $h 2>/dev/null; do sleep .1; i=$((i + 1)); done
  if [ ! -e "$f" ]; then kill -KILL $h 2>/dev/null; wait $h; return 1; fi
  while kill -0 $h 2>/dev/null; do wait $h; done
  [ -s "$f" ]
}
# La placa comprime casi sin gastar (Nvidia; después AMD e Intel); si no puede, lo hace el procesador.
[ -e /dev/nvidiactl ] && grabar -c h264_nvenc && exit 0
for p in /dev/dri/renderD*; do [ $fin = 1 ] && break; grabar -c h264_vaapi -d "$p" && exit 0; done
[ $fin = 0 ] && grabar -c libx264 -p preset=veryfast
