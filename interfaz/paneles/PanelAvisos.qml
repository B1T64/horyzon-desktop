// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.piezas.tarjetas
import qs.servicios

Panel {
    nombre: "avisos"
    ancho: 760
    Row {
        padding: 16
        spacing: 20
        Column {
            id: izquierda
            width: 300
            spacing: Tema.entrePartes
            Pieza { pid: "calendario"; donde: "menu" }
            Rectangle { width: parent.width; height: 1; color: Tema.borde }
            Pieza { pid: "clima"; donde: "menu" }
            Tiempo {}
        }
        Rectangle { width: 1; height: izquierda.height; color: Tema.borde }
        ListaAvisos { donde: "menu"; alto: izquierda.height }
    }
}
