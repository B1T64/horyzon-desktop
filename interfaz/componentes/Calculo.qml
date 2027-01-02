// SPDX-License-Identifier: GPL-3.0-only
// Una cuenta o una conversión: se le pone "texto" y deja el resultado. Las hace el motor, las mismas que entiende el buscador.
import QtQuick
import qs.servicios

Item {
    id: raiz
    property string texto
    property string resultado // vacío si todavía no es una cuenta
    onTextoChanged: if (texto) Motor.pedir("calcular", { texto }); else resultado = ""
    Connections { target: Motor; function onCalculado(texto: string, resultado: string): void { if (texto === raiz.texto) raiz.resultado = resultado; } }
}
