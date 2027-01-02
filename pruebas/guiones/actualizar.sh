# SPDX-License-Identifier: GPL-3.0-only
# Instalar y actualizar con obtener.sh cuando algo sale mal: cortes, una versión que no compila, otro contenido en el origen. Con un proyecto y un sudo de mentira: no instala nada.
FALLAS=0
es() { if [[ $2 == "$3" ]]; then echo "bien  $1: $2"; else echo "MAL   $1: «$2» (esperaba «$3»)"; FALLAS=$((FALLAS+1)); fi; }
F=$T/obtener; rm -rf "$F"; mkdir -p "$F/bin" "$F/casa" "$F/origen/datos"; O=$F/origen D=$F/casa/.local/share/horyzon-desktop
printf '#!/bin/sh\necho "$@" >> "%s/sudo.log"\n' "$F" > "$F/bin/sudo"; chmod +x "$F/bin/sudo"
g() { git -C "$O" -c user.name=prueba -c user.email=prueba@example.invalid "$@"; }
publicar() { echo "$1" > "$O/version"; g add -A; g commit -qm "$1"; }
obtener() { env HOME="$F/casa" PATH="$F/bin:$PATH" HORYZON_ORIGEN="$O" GIT_CONFIG_GLOBAL=/dev/null bash "$@" > "$F/salida.txt" 2>&1; tail -1 "$F/salida.txt"; }
quedo() { echo "código $(cat "$D/version" 2>/dev/null), programa $(cat "$D/bin/horyzon" 2>/dev/null)"; }
printf '#!/bin/sh\ncd "$(dirname "$0")"; [ ! -e roto ] || { echo no compila; echo ERROR; exit 1; }\nmkdir -p bin; cp version bin/horyzon; version > bin/version; echo LISTO\n' > "$O/construir.sh"
sed -n '/^version()/,/^}/p' construir.sh | sed -i '1r /dev/stdin' "$O/construir.sh"; sed -i '1s/sh$/bash/' "$O/construir.sh" # la de verdad, que arma el número
numero() { sed 's/ (.*//' "$D/bin/version"; }
printf '#!/bin/sh\necho LISTO\n' > "$O/instalar.sh"; printf '#!/bin/sh\necho LISTO\n' > "$O/preparar-noble.sh"; chmod +x "$O"/*.sh; echo nada > "$O/datos/paquetes.txt"; echo nada > "$O/datos/paquetes-noble.txt"; printf "# uno\ncosa otra\n" > "$O/datos/paquetes-arch.txt"; echo bin > "$O/.gitignore"; echo de fábrica > "$O/retocado"; cp obtener.sh "$O/"; cp datos/*.sources datos/horyzon.desktop "$O/datos/"; mkdir "$F/sesiones"; cp datos/horyzon.desktop "$F/sesiones/"
g init -q -b main; publicar 1

# El guion llega cortado en cualquier lado: no hace nada.
largo=$(($(wc -c < obtener.sh) - $(tail -1 obtener.sh | wc -c)))
for n in $(seq 1 97 $largo) $(seq $((largo - 3)) $((largo + 7))); do head -c "$n" obtener.sh | env HOME="$F/casa" PATH="$F/bin:$PATH" HORYZON_ORIGEN="$O" bash > /dev/null 2>&1; done
es "el guion cortado no hace nada" "$(cat "$F/sudo.log" 2>/dev/null | wc -l) $(ls -A "$F/casa" | wc -l)" "0 0"

mv "$O" "$O.lejos"; es "sin conexión, avisa" "$(obtener obtener.sh)" ERROR; mv "$O.lejos" "$O"
mkdir -p "$D"; git init -q "$D" # lo que queda si se corta la luz mientras baja
es "después de un corte se puede repetir" "$(obtener obtener.sh) $(quedo)" "LISTO código 1, programa 1"
[ -e "$D/version" ] || { rm -rf "$D"; obtener obtener.sh > /dev/null; }
echo mío > "$D/retocado"
touch "$O/roto"; publicar 2; es "una versión que no compila" "$(obtener obtener.sh)" ERROR; es "y queda la que andaba" "$(quedo)" "código 1, programa 1"
git -C "$D" pull -q origin HEAD; git -C "$D" update-ref refs/horyzon/tenida HEAD~1 # cortada a la fuerza, con el código nuevo ya puesto
es "si además se cortó la luz, también" "$(obtener obtener.sh) $(quedo)" "ERROR código 1, programa 1"
rm "$O/roto"; publicar 3; es "la siguiente entra" "$(obtener obtener.sh) $(quedo)" "LISTO código 3, programa 3"
es "volver a la anterior, sin conexión" "$(mv "$O" "$O.lejos"; obtener "$D/obtener.sh" volver; mv "$O.lejos" "$O") $(quedo)" "LISTO código 1, programa 1"
es "y otra vez a la nueva" "$(obtener obtener.sh) $(quedo)" "LISTO código 3, programa 3"
es "no deja marcas" "$(git -C "$D" for-each-ref --format='%(refname)' refs/horyzon)" refs/horyzon/anterior
es "lo que cambiaste a mano sigue" "$(cat "$D/retocado")" mío

# Versiones numeradas: baja la última etiqueta y no lo último de main.
g tag -a v0.1.0 -m uno; publicar 4; es "lo que todavía no es una versión no llega" "$(obtener obtener.sh) $(quedo) $(numero)" "LISTO código 3, programa 3 0.1.0"
mv "$D" "$D.antes"; es "ni a quien instala de cero" "$(obtener obtener.sh) $(quedo) $(numero)" "LISTO código 3, programa 3 0.1.0"; rm -rf "$D"; mv "$D.antes" "$D"
g tag v0.9.0; printf '# Cambios\n\n## 0.10.0\n- Lo nuevo\n\n## 0.9.0\n- Lo viejo\n' > "$O/CAMBIOS.md"; publicar 5; g tag -a v0.10.0 -m diez; publicar 6; g tag v0.11.0-rc1; publicar 7
es "la 0.10 es más nueva que la 0.9, y una rc no le llega a nadie" "$(obtener obtener.sh) $(quedo) $(numero)" "LISTO código 5, programa 5 0.10.0"
es "cuenta qué cambió, solo lo último" "$(grep -c 'Lo nuevo' "$F/salida.txt") $(grep -c 'Lo viejo' "$F/salida.txt")" "1 0"
es "volver a la versión anterior" "$(obtener "$D/obtener.sh" volver) $(quedo) $(numero)" "LISTO código 3, programa 3 0.1.0"
es "lo último de main, pidiéndolo" "$(HORYZON_VERSION=main obtener obtener.sh) $(quedo) $(numero)" "LISTO código 7, programa 7 0.10.0 y 2 cambios más"
es "quien está más adelante que la última versión no vuelve atrás" "$(obtener obtener.sh) $(quedo)" "LISTO código 7, programa 7"
publicar 8; printf '#!/bin/sh\ncase "$*" in *ls-remote*) exit 128;; esac\nexec %s "$@"\n' "$(command -v git)" > "$F/bin/git"; chmod +x "$F/bin/git"
es "si no puede saber cuál es la última, no baja otra cosa" "$(obtener obtener.sh) $(quedo)" "ERROR código 7, programa 7"; rm "$F/bin/git"
g tag v0.11.0; es "y la siguiente versión sí" "$(obtener obtener.sh) $(quedo) $(numero)" "LISTO código 8, programa 8 0.11.0"
# En qué sistemas se instala: por la base de Ubuntu, no por el nombre. El guion es el mismo, con otra ficha del sistema.
en_sistema() { printf "$1" > "$F/sistema"; sed "s|/etc/os-release|$F/sistema|; s/segundosAviso=10/segundosAviso=0/; s|/usr/share/wayland-sessions|$F/sesiones|" obtener.sh > "$F/obtener-otro.sh"; obtener "$F/obtener-otro.sh"; }
es "Mint 27 sí" "$(en_sistema 'ID=linuxmint\nVERSION_ID="27"\nUBUNTU_CODENAME=resolute\n')" LISTO
es "Mint 22 también" "$(en_sistema 'ID=linuxmint\nVERSION_ID="22.1"\nUBUNTU_CODENAME=noble\n')" LISTO
es "Debian tampoco" "$(en_sistema 'ID=debian\nVERSION_ID="13"\n') $(grep -c 'en Ubuntu 26.04 y 24.04, Linux Mint 27 y 22, y Arch Linux' "$F/salida.txt")" "ERROR 1"
# Su nombre en la pantalla de ingreso: se agrega una vez, se saca solo si es el suyo y nunca frena lo demás.
con_sesiones() { rm -f "$F/sudo.log"; sed "s|/usr/share/wayland-sessions|$F/sesiones|" obtener.sh > "$F/obtener-otro.sh"; obtener "$F/obtener-otro.sh"; }
es "si la entrada ya está, no la repite" "$(con_sesiones) $(grep -c sesiones "$F/sudo.log")" "LISTO 0"
rm "$F/sesiones/horyzon.desktop"; es "si no está, la agrega" "$(con_sesiones) $(grep -c "^install -Dm644 $D/datos/horyzon.desktop $F/sesiones/horyzon.desktop" "$F/sudo.log")" "LISTO 1"
mkdir -p "$F/otro"; sed "s|/usr/share/wayland-sessions|$F/sesiones|; s/segundosClave=60/segundosClave=1/" instalar.sh > "$F/otro/instalar.sh"
# sacar <qué hace sudo con la contraseña> <qué se aprieta en la terminal; nada = no hay terminal>
sacar() {
  printf '#!/bin/sh\n%s\n' "$1" > "$F/otro/sudo"; chmod +x "$F/otro/sudo"; [ -n "$AJENA" ] || cp datos/horyzon.desktop "$F/sesiones/"
  local a=(env HOME="$F/casa" XDG_CONFIG_HOME="$F/casa/.config" PATH="$F/otro:$PATH" bash "$F/otro/instalar.sh" sacar)
  if [ -n "$2" ]; then { sleep .5; printf "$2"; sleep 2; } | timeout 20 script -qec "${a[*]@Q}" /dev/null; else timeout 20 setsid -w "${a[@]}" < /dev/null; fi 2>&1 | tr -d '\r' > "$F/salida.txt"
  echo "$(tail -1 "$F/salida.txt") $(ls "$F/sesiones" | wc -l) $(grep -c 'Para sacarla: sudo rm' "$F/salida.txt")"
}
pide='[ "$1" != -n ] || exit 1;'
es "al sacarlo con la contraseña ya puesta, se va" "$(sacar 'shift; exec "$@"')" "LISTO 0 0"
es "pidiéndola, también" "$(sacar "$pide"' exec "$@"' '\n')" "LISTO 0 0"
es "si no la saben, termina igual y dice qué falta" "$(sacar "$pide exit 1" '\n')" "LISTO 1 1"
es "sin terminal, también" "$(sacar "$pide"' exec "$@"')" "LISTO 1 1"
es "si no hay nadie, no se queda esperando" "$(sacar "$pide"' exec "$@"' ' ')" "LISTO 1 1"
es "con Ctrl+C, también termina" "$(sacar "$pide"' exec "$@"' '\003')" "LISTO 1 1"
echo "Name=Horyzon" > "$F/sesiones/horyzon.desktop"; es "la de otro no se toca" "$(AJENA=1 sacar 'shift; exec "$@"')" "LISTO 1 0"
cp datos/horyzon.desktop "$F/sesiones/"
# Arch, con un pacman de mentira: lo que no está en "tiene" falta.
printf '#!/bin/sh\n[ "$1" = -T ] || exit 9; shift; f=0; for p; do grep -qx "$p" "%s/tiene" || { echo "$p"; f=127; }; done; exit $f\n' "$F" > "$F/bin/pacman"; chmod +x "$F/bin/pacman"
en_arch() { rm -f "$F/sudo.log"; printf '%s\n' $1 > "$F/tiene"; en_sistema 'ID=arch\nNAME="Arch Linux"\n'; }
es "Arch: agrega lo que falta actualizando todo junto, y lo avisa" "$(en_arch "git ca-certificates cosa") $(cat "$F/sudo.log") $(grep -c 'pacman -Syu' "$F/salida.txt")" "LISTO pacman -Syu --needed --noconfirm otra 1"
es "Arch: si no falta nada, no toca el sistema" "$(en_arch "git ca-certificates cosa otra") $(cat "$F/sudo.log" 2>/dev/null | wc -l)" "LISTO 0"
es "uno basado en Arch avisa que no está probado, sin tocar nada" "$(rm -f "$F/sudo.log"; en_sistema 'ID=cachyos\nID_LIKE=arch\nNAME=CachyOS\n') $(grep -c 'CachyOS se basa en Arch' "$F/salida.txt") $(cat "$F/sudo.log" 2>/dev/null | wc -l)" "ERROR 1 0"
es "y se puede probar igual" "$(HORYZON_FAMILIA=arch en_sistema 'ID=cachyos\nID_LIKE=arch\nNAME=CachyOS\n')" LISTO
es "SteamOS no, ni lo sugiere" "$(en_sistema 'ID=steamos\nID_LIKE=arch\nNAME=SteamOS\n') $(grep -c 'se basa en Arch' "$F/salida.txt")" "ERROR 0"; rm "$F/bin/pacman"
# El PPA: con la llave que dice Launchpad, y sin repetirlo si ya está.
es "la llave guardada es la del PPA" "$(python3 -c "
import base64,hashlib
l=[x.strip() for x in open('datos/duxlabs-ubuntu-dux-repo-resolute.sources')]
b=base64.b64decode(''.join(x for x in l[l.index('.')+1:l.index('-----END PGP PUBLIC KEY BLOCK-----')] if x[:1]!='='))
n=int.from_bytes(b[1:3],'big'); print(hashlib.sha1(b'\\x99'+b[1:3+n]).hexdigest().upper())")" 6354D7C7146C2DD8F98892895ABFA2A5F21E824E
con_listas() { rm -f "$F/sudo.log"; sed "s|/etc/apt/sources.list.d|$F/listas|g; s|/usr/share/wayland-sessions|$F/sesiones|" obtener.sh > "$F/obtener-otro.sh"; obtener "$F/obtener-otro.sh"; }
mkdir "$F/listas"; es "sin el PPA, lo agrega" "$(con_listas) $(grep "^install -m644 $D/datos/duxlabs-ubuntu-dux-repo-resolute.sources $F/listas/" "$F/sudo.log" | sort -u | wc -l)" "LISTO 1"
echo "deb https://ppa.launchpadcontent.net/duxlabs/dux-repo/ubuntu resolute main" > "$F/listas/otro-nombre.list"; es "si ya estaba, no lo repite" "$(con_listas) $(grep -c '^install' "$F/sudo.log")" "LISTO 0"
publicar 8b; g tag -f v0.11.0 > /dev/null; es "una versión que cambió después de publicada no la toma" "$(obtener obtener.sh) $(quedo)" "ERROR código 8, programa 8"
mkdir "$F/ajena"; echo mío > "$F/ajena/version"; es "no pisa una carpeta que ya tenía otra cosa" "$(HORYZON_DESTINO=$F/ajena obtener obtener.sh) $(cat "$F/ajena/version")" "ERROR mío"
es "lo que cambiaste a mano sigue después de todo eso" "$(cat "$D/retocado")" mío
g tag -d $(g tag) > /dev/null
g checkout -q --orphan otra; publicar 9; g branch -qM otra main; es "si el origen ya no es el mismo, no lo toma" "$(obtener obtener.sh) $(quedo)" "ERROR código 8, programa 8"
git clone -q --depth 1 "file://$O" "$F/corto"; rm -rf "$D"; O=$F/corto; es "desde una copia recortada, como en la CI" "$(obtener obtener.sh) $(quedo)" "LISTO código 9, programa 9"
# Con un niri o un Quickshell viejo no entra la versión nueva, y queda la que andaba.
con_versiones() { printf '#!/bin/sh\necho "niri %s (abc)"\n' "$1" > "$F/bin/niri"; printf '#!/bin/sh\necho "quickshell %s, revision abc"\n' "$2" > "$F/bin/quickshell"; chmod +x "$F/bin/niri" "$F/bin/quickshell"; obtener obtener.sh; }
cp revisar.sh "$O/"; publicar 10
es "con un Quickshell viejo no se instala" "$(con_versiones 26.12 0.2.1) $(quedo) $(grep -c 'Hay Quickshell 0.2.1' "$F/salida.txt")" "ERROR código 9, programa 9 1"
es "con un niri viejo, tampoco" "$(con_versiones 26.04 0.3.2) $(quedo) $(grep -c 'Hay niri 26.04' "$F/salida.txt")" "ERROR código 9, programa 9 1"
es "con los que alcanzan, sí" "$(con_versiones 26.12 0.3.0) $(quedo)" "LISTO código 10, programa 10"
echo "fallas: $FALLAS"
