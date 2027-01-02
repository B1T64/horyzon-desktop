#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Compila niri (GPL-3.0) y xwayland-satellite (MPL-2.0) con los arreglos de parches/. Dice LISTO o ERROR.
# No instala nada en el sistema: baja el compilador y las bibliotecas de Ubuntu a .trabajo/rust y deja los programas en bin/.
# Con HORYZON_PRUEBAS=1 arma también bin/monitores, el niri con pantallas de mentira que usan las pruebas de dos monitores.
# Sin esto Horyzon anda igual con los del sistema, pero las ventanas X11 no se arrastran, arrastrar de costado desliza el escritorio y algunos cuadros de guardar no flotan.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
trap '[ $? = 0 ] && echo LISTO || echo ERROR' EXIT
command -v apt-get dpkg > /dev/null || { echo "Por ahora niri con los arreglos se compila solo en Ubuntu y Mint. Horyzon anda igual con el del sistema; qué se pierde está al principio de este archivo."; exit 1; }
r=$PWD/.trabajo/rust; export TMPDIR=$PWD/.trabajo/tmp; mkdir -p "$r/deb" "$r/raiz" "$TMPDIR" bin
# niri pide Rust 1.88 o más. Ubuntu 24.04 (y Linux Mint 22) dan 1.75 como "rustc"; el nuevo está con el número en el nombre.
v=; [ "$(. /etc/os-release && echo "${UBUNTU_CODENAME:-}")" = noble ] && v=-1.91
paquetes="cargo$v rustc$v libclang-dev libxcb-cursor-dev libudev-dev libgbm-dev libxkbcommon-dev libegl-dev libwayland-dev libinput-dev libdbus-1-dev libsystemd-dev libseat-dev libpipewire-0.3-dev libpango1.0-dev libdisplay-info-dev"
u=$r/raiz/usr; l=$u/lib/x86_64-linux-gnu
if [ "$(cat "$r/paquetes" 2>/dev/null)" != "$paquetes" ]; then
  lista=$(apt-get install -s $paquetes | awk '/^Inst/{print $2}')
  # apt-get deja el archivo a medias con su nombre final: se bajan aparte y se mueven enteros. De a uno tardaba seis minutos.
  rm -rf "$r/bajando"; mkdir "$r/bajando"
  faltan=(); for p in $lista; do compgen -G "$r/deb/${p}_*.deb" >/dev/null || faltan+=("$p"); done
  if [ ${#faltan[@]} -gt 0 ]; then (cd "$r/bajando"; apt-get download -q "${faltan[@]}"); mv "$r/bajando"/*.deb "$r/deb/"; fi
  for d in "$r"/deb/*.deb; do dpkg -x "$d" "$r/raiz"; done
  # Los .so sueltos de los paquetes -dev apuntan a bibliotecas que ya tiene el sistema.
  find "$l" -maxdepth 1 -xtype l -name '*.so' | while read -r e; do [ -e "/usr/lib/x86_64-linux-gnu/$(readlink "$e")" ] && ln -sfn "/usr/lib/x86_64-linux-gnu/$(readlink "$e")" "$e"; done
  rm -f "$l"/libxcb-cursor.a
  # Con los -dev ya instalados en el sistema, alguna de las dos carpetas puede no existir.
  for p in "$l"/pkgconfig/*.pc "$u"/share/pkgconfig/*.pc; do if [ -e "$p" ]; then sed -i "s|=/usr|=$u|" "$p"; fi; done
  echo "$paquetes" > "$r/paquetes"
fi
export PATH=${v:+$u/lib/rust$v/bin:}$u/bin:$PATH CARGO_HOME=$r/cargo LD_LIBRARY_PATH=$l${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH} RUSTFLAGS="-L $l"
export PKG_CONFIG_PATH=$l/pkgconfig:$u/share/pkgconfig PKG_CONFIG_ALLOW_SYSTEM_CFLAGS=1
# Los encabezados propios de clang van solo si el sistema no los tiene: con las dos copias se tapan entre sí.
clang=; ls -d /usr/lib/llvm-*/lib/clang/*/include >/dev/null 2>&1 || clang=" -I$(echo "$u"/lib/llvm-*/lib/clang/*/include)"
export BINDGEN_EXTRA_CLANG_ARGS="-I$u/include -I$u/include/x86_64-linux-gnu$clang"
export CARGO_PROFILE_RELEASE_LTO=false CARGO_PROFILE_RELEASE_DEBUG=false
memoria=3500M # compilar niri no puede colgar una PC de 8 GB: si se pasa, falla la compilación y no el resto
prioridad=15  # de 0 a 19: casi lo último en usar el procesador
tope=(); systemd-run --user --scope -q true 2>/dev/null && tope=(systemd-run --user --scope -q -p MemoryMax=$memoria -p MemorySwapMax=0)
niri=916ab0abcf2f5cb1021fd9c8e10689c01908aa54     # v26.12
satelite=b83eab900644e4c7c77982ce3d44cb490f0c5e1d # v0.8.3
compilar() { # nombre commit dirección [otro programa del mismo código]
  local f=$PWD/.trabajo/fuentes/$1 p
  [ -d "$f/.git" ] || git init -q "$f"
  git -C "$f" cat-file -e "$2^{commit}" 2>/dev/null || git -C "$f" fetch -q --depth 1 "$3" "$2"
  # Los archivos que agregó el parche anterior también se van: si no, el nuevo no entra.
  git -C "$f" checkout -q -f "$2"; git -C "$f" clean -qfd
  git -C "$f" apply "$PWD/parches/$1.patch"
  [ ! -d "parches/$1" ] || cp -r "parches/$1/." "$f/" # los archivos nuevos, enteros: los trae parches/guardar
  "${tope[@]}" nice -n $prioridad cargo build --release --locked -j"${TAREAS:-4}" --manifest-path "$f/Cargo.toml" --bin "$1" ${4:+--bin "$4"}
  for p in "$1" ${4:-}; do install -m755 "$f/target/release/$p" "bin/$p.nuevo" && mv "bin/$p.nuevo" "bin/$p"; done
}
[ "${1:-}" = niri ] || compilar xwayland-satellite $satelite https://github.com/Supreeeme/xwayland-satellite.git
[ "${1:-}" = x11 ] || compilar niri $niri https://github.com/YaLTeR/niri.git ${HORYZON_PRUEBAS:+monitores}
