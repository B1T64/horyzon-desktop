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
    Letra { text: "Quedan " + Disco.gb(Disco.libre); fuerte: true; tamano: Tema.letraGrande }
    Nivel { width: raiz.width; valor: raiz.usado; tinta: raiz.usado > Catalogo.discoLleno ? Tema.alerta : Tema.acento }
    Letra { text: "De " + Disco.gb(Disco.total) + " · usado " + Catalogo.pc(raiz.usado); tamano: Tema.letraChica; color: Tema.tenue }
}
