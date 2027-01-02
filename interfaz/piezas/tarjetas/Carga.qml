// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: raiz
    width: 240
    spacing: 7
    Letra { text: Bateria.hay ? "Batería al " + Bateria.nivel + "%" : "Esta PC no tiene batería"; fuerte: true; tamano: Tema.letraGrande }
    Nivel { width: raiz.width; valor: Bateria.nivel / 100; tinta: Bateria.poca ? Tema.alerta : Bateria.enchufada ? Tema.segundo : Tema.acento }
    Letra { text: Bateria.estado; tamano: Tema.letraChica; color: Tema.tenue }
}
