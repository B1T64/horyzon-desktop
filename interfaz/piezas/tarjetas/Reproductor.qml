// SPDX-License-Identifier: GPL-3.0-only
// Lo que suena, en chico: tapa, nombre y botones.
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Item {
    id: raiz
    property string donde
    readonly property var m: Sonido.musica
    readonly property bool hay: donde !== "menu" || m !== null
    implicitWidth: 380
    implicitHeight: 72
    Rectangle { visible: raiz.donde === "menu"; anchors.fill: parent; radius: 14; color: Qt.alpha(Tema.superficie, 0.7) }
    Image { id: tapa; x: 10; y: 10; width: 52; height: 52; source: raiz.m?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize { width: 104; height: 104 } }
    Icono { visible: tapa.status !== Image.Ready; anchors.fill: tapa; nombre: raiz.m?.desktopEntry || "audio-x-generic" }
    Column {
        anchors { left: tapa.right; leftMargin: 12; right: controles.left; verticalCenter: parent.verticalCenter }
        Letra { width: parent.width; text: raiz.m ? raiz.m.trackTitle || raiz.m.identity : "No suena nada"; fuerte: true }
        Letra { width: parent.width; text: raiz.m?.trackArtist ?? ""; color: Tema.tenue; tamano: 12 }
    }
    Row {
        id: controles
        visible: raiz.m !== null
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        Boton { visible: raiz.m?.canGoPrevious ?? false; onTocado: raiz.m.previous(); Simbolo { nombre: "media-skip-backward-symbolic" } }
        Boton { onTocado: raiz.m.togglePlaying(); Simbolo { nombre: raiz.m?.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic" } }
        Boton { visible: raiz.m?.canGoNext ?? false; onTocado: raiz.m.next(); Simbolo { nombre: "media-skip-forward-symbolic" } }
    }
}
