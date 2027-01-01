// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: raiz
    readonly property real usado: Disco.total ? 1 - Disco.libre / Disco.total : 0
    width: 240
    spacing: 7
    Letra { text: "Quedan " + Disco.gb(Disco.libre); fuerte: true; tamano: 15 }
    Rectangle { width: raiz.width; height: 8; radius: 4; color: Qt.alpha(Tema.texto, 0.12); Rectangle { width: Math.max(8, parent.width * raiz.usado); height: 8; radius: 4; color: raiz.usado > 0.9 ? Tema.alerta : Tema.acento } }
    Letra { text: "De " + Disco.gb(Disco.total) + " · usado " + Catalogo.pc(raiz.usado); tamano: 12; color: Tema.tenue }
}
