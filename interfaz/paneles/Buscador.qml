// SPDX-License-Identifier: GPL-3.0-only
// IDEA de KRunner: un solo lugar para abrir, calcular y convertir. Sin texto muestra lo que más se usa.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Panel {
    nombre: "buscador"
    ancho: 620
    arriba: 220
    Column {
        id: raiz
        property int elegido: 0
        readonly property var resultados: Moneda.sumar(entrada.text, Motor.resultados)
        padding: 10
        readonly property int renglon: 48
        readonly property int letra: 18 // lo que se escribe: es lo que hay que ver
        spacing: Tema.juntas
        focus: true
        function usar(i: int): void {
            const r = resultados[i];
            if (!r) return;
            if (r.cuenta) Motor.pedir("copiar", { texto: r.cuenta.replace(/\u202F/g, "") });
            else if (r.comando) Motor.pedir("lanzar", { comando: r.comando });
            else Motor.pedir("abrir", { id: r.id });
            Motor.panel = "";
        }
        // Clic derecho: la carpeta de un archivo, o el menú de un programa: fijarlo en el dock, cerrarlo.
        function masCosas(r: var, donde: point, pantalla: var): bool {
            if (r.archivo) Motor.correr(["xdg-open", r.archivo.replace(/\/[^/]*$/, "")]);
            else if (!Ventanas.menu(r.id ?? "", donde, pantalla)) return false;
            Motor.panel = "";
            return true;
        }
        Component.onCompleted: { entrada.text = Motor.textoInicial; Motor.pedir("buscar", { texto: entrada.text }); entrada.forceActiveFocus(); }
        Connections { target: Motor; function onTextoInicialChanged(): void { if (Motor.textoInicial) entrada.text = Motor.textoInicial; } }
        readonly property bool conTeclado: Window.active
        onConTecladoChanged: if (conTeclado) Motor.esperando = false
        Component.onDestruction: Motor.esperando = false
        Rectangle {
            width: raiz.width - 2 * raiz.padding
            height: raiz.renglon
            radius: Tema.radioCampo
            color: Tema.campo
            Simbolo { id: lupa; nombre: "system-search-symbolic"; tinta: Tema.acento; x: 15; anchors.verticalCenter: parent.verticalCenter }
            TextInput {
                id: entrada
                anchors { left: lupa.right; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
                color: Tema.texto
                selectionColor: Tema.acento
                clip: true
                font { family: Tema.letra; pixelSize: raiz.letra }
                onTextChanged: { raiz.elegido = 0; Motor.pedir("buscar", { texto: text }); if (Moneda.entender(text)) Moneda.pedir(); }
                onAccepted: raiz.usar(raiz.elegido)
                Keys.onDownPressed: raiz.elegido = Math.min(raiz.elegido + 1, raiz.resultados.length - 1)
                Keys.onUpPressed: raiz.elegido = Math.max(raiz.elegido - 1, 0)
                Letra { visible: !entrada.text; text: "Programas, archivos, cuentas, dólares…"; color: Tema.tenue; tamano: raiz.letra }
            }
        }
        Repeater {
            model: raiz.resultados.length // y no la lista: con cada letra se harían todas las filas de nuevo
            Rectangle {
                id: fila
                required property int index
                readonly property var modelData: raiz.resultados[index] ?? ({})
                width: raiz.width - 2 * raiz.padding
                height: raiz.renglon
                radius: Tema.radioCampo
                color: index === raiz.elegido ? Qt.alpha(Tema.acento, 0.24) : "transparent"
                Icono { id: dibujo; nombre: fila.modelData.icono; implicitSize: 34; x: 8; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    anchors { left: dibujo.right; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
                    Text { width: parent.width; elide: Text.ElideRight; text: fila.modelData.nombre; textFormat: Text.PlainText; color: fila.modelData.cuenta ? Tema.segundo : Tema.texto; font { family: Tema.letra; pixelSize: fila.modelData.cuenta ? 19 : 15; weight: Font.Medium } }
                    Text { width: parent.width; elide: Text.ElideRight; visible: text; text: fila.modelData.detalle; textFormat: Text.PlainText; color: Tema.tenue; font { family: Tema.letra; pixelSize: Tema.letraChica } }
                }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onPositionChanged: raiz.elegido = fila.index; onClicked: e => { if (e.button === Qt.LeftButton || !raiz.masCosas(fila.modelData, mapToItem(null, e.x, e.y), fila.QsWindow.window.screen)) raiz.usar(fila.index); } }
            }
        }
    }
}
