// SPDX-License-Identifier: GPL-3.0-only
// Los botones de la ventana: en este escritorio las ventanas no tienen barra propia. IDEA de Unite (GNOME) y Unity.
import QtQuick
import qs.componentes
import qs.servicios

Row {
    readonly property var actual: Motor.ventanaActual
    readonly property bool hay: actual !== null
    Boton { onTocado: Motor.pedir("minimizar", { id: actual.id }); Simbolo { nombre: "window-minimize-symbolic"; implicitSize: 15 } }
    Boton { onTocado: Motor.pedir("agrandar", { id: actual.id }); Simbolo { nombre: "window-maximize-symbolic"; implicitSize: 15 } }
    Boton { fondoActivo: Qt.alpha(Tema.alerta, 0.5); activo: encima; onTocado: Motor.pedir("cerrar", { id: actual.id }); Simbolo { nombre: "window-close-symbolic"; implicitSize: 15 } }
}
