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
    implicitWidth: Tema.anchoUtil
    readonly property int ladoTapa: 52
    implicitHeight: 72
    Rectangle { visible: raiz.donde === "menu"; anchors.fill: parent; radius: Tema.radioTarjeta; color: Tema.tarjeta }
    Image { id: tapa; x: (raiz.height - raiz.ladoTapa) / 2; y: x; width: raiz.ladoTapa; height: raiz.ladoTapa; source: raiz.m?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize { width: 2 * raiz.ladoTapa; height: 2 * raiz.ladoTapa } }
    Icono { visible: tapa.status !== Image.Ready; anchors.fill: tapa; nombre: raiz.m?.desktopEntry || "audio-x-generic" }
    Column {
        anchors { left: tapa.right; leftMargin: 12; right: controles.left; verticalCenter: parent.verticalCenter }
        Letra { width: parent.width; text: raiz.m ? raiz.m.trackTitle || raiz.m.identity : "No suena nada"; fuerte: true }
        Letra { width: parent.width; text: raiz.m?.trackArtist ?? ""; color: Tema.tenue; tamano: Tema.letraChica }
    }
    Row {
        id: controles
        visible: raiz.m !== null
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        Boton { visible: raiz.m?.canGoPrevious ?? false; seguido: true; onTocado: raiz.m.previous(); Simbolo { nombre: "media-skip-backward-symbolic" } }
        Boton { onTocado: raiz.m.togglePlaying(); Simbolo { nombre: raiz.m?.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic" } }
        Boton { visible: raiz.m?.canGoNext ?? false; seguido: true; onTocado: raiz.m.next(); Simbolo { nombre: "media-skip-forward-symbolic" } }
    }
}
