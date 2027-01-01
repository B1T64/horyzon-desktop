// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: raiz
    width: 240
    spacing: 7
    Letra { text: Bateria.hay ? "Batería al " + Bateria.nivel + "%" : "Esta PC no tiene batería"; fuerte: true; tamano: 15 }
    Rectangle { width: raiz.width; height: 8; radius: 4; color: Qt.alpha(Tema.texto, 0.12); Rectangle { width: Math.max(8, parent.width * Bateria.nivel / 100); height: 8; radius: 4; color: Bateria.poca ? Tema.alerta : Bateria.enchufada ? Tema.segundo : Tema.acento } }
    Letra { text: Bateria.estado; tamano: 12; color: Tema.tenue }
}
