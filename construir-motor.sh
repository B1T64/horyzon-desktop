#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Compila niri (GPL-3.0) y xwayland-satellite (MPL-2.0) con los arreglos de Horyzon: su código está en motor/. Dice LISTO o ERROR.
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
export GIT_CEILING_DIRECTORIES=$PWD/motor # que no se crean parte de Horyzon: dirían su versión, y cada commit los recompilaría
compilar() { # nombre [otro programa del mismo código]
  local commit p
  commit=$(awk -v p="$1" '$1 == p {print substr($3, 1, 7)}' motor/origen.txt)
  # NIRI_BUILD_COMMIT: lo que contesta "niri --version", de qué commit de ellos sale y que está modificado.
  NIRI_BUILD_COMMIT=$commit-modified CARGO_TARGET_DIR=$PWD/.trabajo/fuentes/$1/target \
    "${tope[@]}" nice -n $prioridad cargo build --release --locked -j"${TAREAS:-4}" --manifest-path "motor/$1/Cargo.toml" --bin "$1" ${2:+--bin "$2"}
  for p in "$1" ${2:-}; do install -m755 ".trabajo/fuentes/$1/target/release/$p" "bin/$p.nuevo" && mv "bin/$p.nuevo" "bin/$p"; done
}
[ "${1:-}" = niri ] || compilar xwayland-satellite
[ "${1:-}" = x11 ] || compilar niri ${HORYZON_PRUEBAS:+monitores}
