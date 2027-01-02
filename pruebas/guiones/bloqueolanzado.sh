# SPDX-License-Identifier: GPL-3.0-only
# antes: eval "$(sed -n 's/^# antes: //p' pruebas/guiones/bloqueocambia.sh)"; q=$(command -v quickshell) || { q=$PWD/.trabajo/quickshell/usr/bin/quickshell; l=$PWD/.trabajo/quickshell/usr/lib/x86_64-linux-gnu; }; mkdir -p "$T/lanza"; printf '#!/bin/sh\nexec env -u QS_DISABLE_FILE_WATCHER LD_LIBRARY_PATH="%s" "%s" "$@"\n' "$l" "$q" > "$T/lanza/quickshell"; chmod +x "$T/lanza/quickshell"; export PATH="$T/lanza:$PATH"
# Lo mismo que bloqueocambia, lanzando a Quickshell sin lo que le prepara iniciar.
. pruebas/encerrado.sh || exit 1
. pruebas/guiones/bloqueocambia.sh
