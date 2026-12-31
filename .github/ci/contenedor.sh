#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Lo que corre adentro del contenedor de los escenarios, como root: contenedor.sh "extras" guiones...
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/../.."
.github/ci/preparar.sh $1
shift
# bwrap necesita espacios de nombres sin privilegios, que Ubuntu restringe en el anfitrión.
sysctl -w kernel.apparmor_restrict_unprivileged_userns=0 || true
[ ! -d /dev/dri ] || chmod -R a+rwX /dev/dri
chown -R prueba: .
runuser -u prueba -- env HOME=/home/prueba HORYZON_LENTO="$HORYZON_LENTO" HORYZON_TOPE="$HORYZON_TOPE" \
  HORYZON_PARALELO="$HORYZON_PARALELO" .github/ci/escenarios.sh "$@"
