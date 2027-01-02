#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Corre los guiones que le pasen. Con el usuario común del contenedor, después de preparar.sh, que ya compiló.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/../.."
chmod +x bin/*
# herramientas.sh busca el español de Tesseract en la copia local: acá es el del sistema.
mkdir -p .trabajo/extra/usr/share/tesseract-ocr/5
ln -sfn /usr/share/tesseract-ocr/5/tessdata .trabajo/extra/usr/share/tesseract-ocr/5/tessdata
case " $* " in *" instalado "*) ./instalar.sh ;; esac
# Sin placa de video: todo se dibuja con el procesador.
export LIBGL_ALWAYS_SOFTWARE=1
exec bash pruebas/todas.sh "$@"
