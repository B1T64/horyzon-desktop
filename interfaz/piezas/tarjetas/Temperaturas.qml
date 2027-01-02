// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios

Row {
    spacing: 22
    Repeater {
        model: [["Procesador", Motor.sistema.temp ?? 0], ["Placa de video", Motor.sistema.tempPlaca ?? 0]].filter(x => x[1] > 0)
        Column {
            required property var modelData
            Letra { text: Math.round(parent.modelData[1]) + "°"; tamano: 26; fuerte: true; color: parent.modelData[1] > Catalogo.caliente ? Tema.alerta : Tema.segundo }
            Letra { text: parent.modelData[0]; tamano: Tema.letraChica; color: Tema.tenue }
        }
    }
    Letra { visible: !(Motor.sistema.temp || Motor.sistema.tempPlaca); text: "Esta PC no dice su temperatura"; color: Tema.tenue }
}
