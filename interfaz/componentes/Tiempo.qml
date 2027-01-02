// SPDX-License-Identifier: GPL-3.0-only
// La cuenta regresiva: empezarla, ver cuánto falta y pararla.
import QtQuick
import qs.servicios
import qs.servicios.equipo

Row {
    spacing: 4
    Simbolo { nombre: "alarm-symbolic"; tinta: Tema.tenue; anchors.verticalCenter: parent.verticalCenter }
    Letra { visible: Cuenta.falta > 0; leftPadding: 6; anchors.verticalCenter: parent.verticalCenter; text: "Faltan " + Cuenta.texto; fuerte: true }
    Repeater {
        model: Cuenta.falta > 0 ? [5] : [5, 15, 25, 60]
        Boton { required property int modelData; seguido: true; onTocado: Cuenta.sumar(modelData); Letra { text: (Cuenta.falta > 0 ? "+" : "") + parent.parent.modelData + " min" } }
    }
    Boton { visible: Cuenta.falta > 0; onTocado: Cuenta.parar(); Letra { text: "Parar"; color: Tema.tenue } }
}
