// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Row {
    spacing: 22
    Component.onCompleted: Moneda.pedir()
    Timer { interval: 1800000; repeat: true; running: !Motor.juego; onTriggered: Moneda.pedir() }
    Repeater {
        model: [["Blue, compra", Moneda.blue?.compra ?? 0], ["Blue, venta", Moneda.blue?.venta ?? 0], ["Oficial", Moneda.tasas?.ARS ?? 0]]
        Column {
            required property var modelData
            Letra { text: parent.modelData[1] ? "$" + Moneda.escribir(parent.modelData[1]) : "—"; tamano: 20; fuerte: true; color: Tema.segundo }
            Letra { text: parent.modelData[0]; tamano: 12; color: Tema.tenue }
        }
    }
}
