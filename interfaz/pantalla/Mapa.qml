// SPDX-License-Identifier: GPL-3.0-only
// El mapa de un grupo sin bordes: las ventanas, las islas y el cuadro de lo que se ve, que se arrastra. IDEA de Driftmap (rywby-dot/driftwm-minimap).
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

LazyLoader {
    active: Lienzo.hay && !Motor.vista && !Motor.completa && !Motor.bloqueado && !Diseno.editando
    PanelWindow {
        id: ventana
        readonly property bool alOtroLado: Motor.ventanas.some(v => v.pegada && v.flotante && !v.escondida) // el video flotante del navegador vive abajo a la derecha
        screen: Lienzo.pantalla
        anchors { bottom: true; right: !alOtroLado; left: alOtroLado }
        margins { left: Diseno.margen; right: Diseno.margen; bottom: Diseno.margen + (Diseno.abajo ? Diseno.barra.lejos + Diseno.alto : 0) }
        implicitWidth: 240
        implicitHeight: Math.round(implicitWidth * (screen?.height ?? 9) / (screen?.width ?? 16))
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "horyzon-mapa"
        BackgroundEffect.blurRegion: Region { item: caja; radius: caja.radius }
        Vidrio {
            id: caja
            anchors.fill: parent
            radius: Tema.radioTarjeta
            Item {
                id: mapa
                anchors { fill: parent; margins: 8 }
                clip: true
                property var quieto: null // mientras se arrastra, el mapa no cambia de tamaño: si no, se escapa de abajo del mouse
                readonly property rect marco: quieto ?? Lienzo.todo
                readonly property real escala: Math.min(width / marco.width, height / marco.height)
                readonly property point corre: Qt.point((width - marco.width * escala) / 2 - marco.x * escala, (height - marco.height * escala) / 2 - marco.y * escala)
                component Cuadro: Rectangle {
                    property rect en
                    x: en.x * mapa.escala + mapa.corre.x; y: en.y * mapa.escala + mapa.corre.y
                    width: Math.max(3, en.width * mapa.escala); height: Math.max(3, en.height * mapa.escala)
                    radius: 3
                }
                function caja(c: var): rect { return Qt.rect(c.x, c.y, c.ancho, c.alto); }
                Repeater {
                    model: ScriptModel { values: Lienzo.islas; objectProp: "id" }
                    Cuadro { required property var modelData; en: mapa.caja(modelData); color: Qt.alpha(Tema.segundo, 0.16); border { width: 1; color: Qt.alpha(Tema.segundo, 0.6) } }
                }
                Repeater {
                    model: ScriptModel { values: Lienzo.ventanas; objectProp: "id" }
                    Cuadro {
                        id: una
                        required property var modelData
                        readonly property int entra: 14 // con menos lugar que esto el ícono no se distingue
                        en: mapa.caja(modelData)
                        color: modelData.id === Motor.actual ? Tema.acento : Qt.alpha(Tema.tenue, 0.55)
                        Icono { visible: parent.width > una.entra && parent.height > una.entra; anchors.centerIn: parent; implicitSize: una.entra - 2; nombre: Motor.ventanas.find(v => v.id === una.modelData.id)?.icono ?? "" }
                    }
                }
                Cuadro { en: Lienzo.vista; color: Qt.alpha(Tema.texto, 0.08); border { width: 2; color: Tema.texto } }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                property point desde // del medio de lo que se ve a donde se lo agarró, en puntos del plano
                property bool movido
                function lugar(e: var): point { return Qt.point((e.x - mapa.x - mapa.corre.x) / mapa.escala, (e.y - mapa.y - mapa.corre.y) / mapa.escala); }
                function medio(c: rect): point { return Qt.point(c.x + c.width / 2, c.y + c.height / 2); }
                function adentro(c: rect, p: point): bool { return p.x >= c.x && p.x <= c.right && p.y >= c.y && p.y <= c.bottom; }
                onPressed: e => { const p = lugar(e), m = medio(Lienzo.vista); mapa.quieto = Lienzo.todo; movido = false; desde = adentro(Lienzo.vista, p) ? Qt.point(p.x - m.x, p.y - m.y) : Qt.point(0, 0); }
                onPositionChanged: e => {
                    const p = lugar(e), m = mapa.marco;
                    movido = true;
                    Lienzo.mirar(Math.max(m.x, Math.min(m.right, p.x - desde.x)), Math.max(m.y, Math.min(m.bottom, p.y - desde.y)), false);
                }
                onReleased: mapa.quieto = null
                onCanceled: mapa.quieto = null
                onClicked: e => {
                    if (movido) return;
                    const p = lugar(e), v = Lienzo.ventanas.filter(x => adentro(mapa.caja(x), p)).pop(), m = v ? medio(mapa.caja(v)) : p;
                    Lienzo.mirar(m.x, m.y, true);
                    if (v) Motor.pedir("enfocar", { id: v.id });
                }
            }
        }
    }
}
