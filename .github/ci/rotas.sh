#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# ENSAYO: los mismos guiones con la interfaz entera y con tres rotas a propósito.
set -uo pipefail
cd "$(dirname "$(readlink -f "$0")")/../.."
chmod +x bin/*; mkdir -p .trabajo/extra/usr/share/tesseract-ocr/5 .trabajo/rotas
ln -sfn /usr/share/tesseract-ocr/5/tessdata .trabajo/extra/usr/share/tesseract-ocr/5/tessdata
case " $* " in *" instalado "*) ./instalar.sh ;; esac
export LIBGL_ALWAYS_SOFTWARE=1
python3 - <<'P'
import re,shutil,os
for v in ['vacia','sinpaneles','sinbarra']:
    d=f'.trabajo/rotas/{v}/interfaz'; shutil.copytree('interfaz',d,dirs_exist_ok=True); f=d+'/shell.qml'; s=open(f).read()
    afuera={'vacia':['Fondo','Suelta','Barra','Dock','Fijada','PARTES'],'sinpaneles':['PARTES'],'sinbarra':['Fondo','Suelta','Barra','Dock']}[v]
    if 'PARTES' in afuera: n=re.subn(r'model: raiz\.partes',r'model: Motor.basico < 0 ? raiz.partes : []',s); assert n[1]==1; s=n[0]
    for p in afuera:
        if p!='PARTES': n=re.subn(r'\n    Variants \{[^\n]*pantalla/%s"\) \}'%p,'',s); assert n[1]==1,p; s=n[0]
    open(f,'w').write(s)
    for x in ['datos','fondo','complementos','bin']:
        if os.path.exists(x) and not os.path.exists(f'.trabajo/rotas/{v}/{x}'): os.symlink(os.path.abspath(x),f'.trabajo/rotas/{v}/{x}')
P
for v in entera vacia sinpaneles sinbarra; do
  [ $v = entera ] && unset HORYZON_INTERFAZ || export HORYZON_INTERFAZ=$PWD/.trabajo/rotas/$v/interfaz
  echo "#### $v"; bash pruebas/todas.sh "$@" | cut -c1-200 || true
  mkdir -p salida/$v; for g in "$@"; do cp .trabajo/prueba/$g.txt salida/$v/; cp .trabajo/prueba/$g/interfaz.log salida/$v/$g.log
    [ $v = entera ] && { mkdir -p salida/fotos/$g; cp .trabajo/prueba/$g/*.png salida/fotos/$g/; }; done 2>/dev/null
done; exit 0
