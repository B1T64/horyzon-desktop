// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs
import qs.componentes

Llave {
    property string pid
    property var c: null
    property var alTocar: null // para hacer otra cosa que prender y apagar
    icono: c?.icono?.() ?? c?.i ?? ""
    titulo: c?.t?.() ?? c?.n ?? ""
    detalle: c?.d?.() ?? ""
    prendido: c?.on?.() ?? false
    puede: c?.puede?.() ?? true
    onTocado: alTocar ? alTocar() : c.f()
}
