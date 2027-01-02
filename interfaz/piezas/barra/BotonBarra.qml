// SPDX-License-Identifier: GPL-3.0-only
// La forma común en la barra: ícono, y un dato al lado si lo tiene.
import QtQuick
import qs.componentes
import qs.servicios

Boton {
    id: raiz
    property string pid
    property var c: null
    property bool seguro: false // apagar y parecidos se tocan dos veces
    readonly property string panel: c?.f ? "" : c?.panel ?? "pieza:" + pid
    readonly property string dato: String(c?.dato?.() ?? "")
    activo: seguro || (panel !== "" && Motor.panel === panel) || (c?.activa?.() ?? false)
    fondoActivo: seguro ? Qt.alpha(Tema.alerta, 0.28) : Tema.elegido
    onTocado: { if (c.pregunta && !seguro) { seguro = true; olvidar.restart(); return; } seguro = false; Catalogo.usar(pid); }
    Timer { id: olvidar; interval: Diseno.msSegundoToque; onTriggered: raiz.seguro = false }
    Row {
        spacing: Tema.juntas
        Icono { visible: !!raiz.c?.app; nombre: raiz.c?.app ?? ""; implicitSize: 20 }
        Simbolo { visible: !raiz.c?.app; anchors.verticalCenter: parent.verticalCenter; nombre: raiz.c?.icono?.() ?? raiz.c?.i ?? ""; tinta: raiz.c?.on?.() ? Tema.acento : Tema.texto }
        Letra { visible: text; anchors.verticalCenter: parent.verticalCenter; text: raiz.seguro ? "¿" + raiz.c.n + "?" : raiz.dato }
    }
}
