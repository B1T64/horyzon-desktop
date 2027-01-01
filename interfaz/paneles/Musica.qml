// SPDX-License-Identifier: GPL-3.0-only
// Lo que suena, en grande. IDEA de Media Controls (GNOME), Dux, Caelestia y Tide Island. La letra viene de lrclib.net y solo si la pedís.
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Panel {
    nombre: "musica"
    ancho: 420
    lado: Qt.AlignRight
    Column {
        id: todo
        readonly property var m: Sonido.musica
        readonly property real util: 380
        property bool conLetra: Motor.ajustes.letra ?? false
        property var letra: [] // { s, t }
        property string avisoLetra: ""
        property real segundo: 0
        padding: 20
        spacing: 14
        function hora(s: real): string { s = Math.max(0, Math.floor(s)); const m = Math.floor(s / 60) % 60, h = Math.floor(s / 3600); return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0"); }
        readonly property string cancion: m ? m.trackTitle + "|" + m.trackArtist : ""
        onCancionChanged: buscarLetra()
        onConLetraChanged: buscarLetra()
        Component.onCompleted: buscarLetra()
        function buscarLetra(): void {
            letra = []; avisoLetra = "";
            if (!conLetra || !m?.trackTitle || !m.trackArtist) return;
            const pedida = cancion;
            avisoLetra = "Buscando la letra…";
            Red.pedir("https://lrclib.net/api/search?track_name=" + encodeURIComponent(m.trackTitle) + "&artist_name=" + encodeURIComponent(m.trackArtist), r => {
                if (pedida !== cancion) return;
                const con = (Array.isArray(r) ? r : []).filter(x => x.syncedLyrics);
                // La versión que dura lo mismo es la que va a tiempo.
                con.sort((a, b) => Math.abs(a.duration - m.length) - Math.abs(b.duration - m.length));
                letra = (con[0]?.syncedLyrics ?? "").split("\n").map(l => l.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/)).filter(x => x).map(x => ({ s: x[1] * 60 + parseFloat(x[2]), t: x[3] }));
                avisoLetra = letra.length ? "" : "No encontré la letra de esta";
            }, () => { if (pedida === cancion) avisoLetra = "No pude conectarme"; });
        }
        Timer { interval: 400; repeat: true; running: true; triggeredOnStart: true; onTriggered: if (todo.m && !barra.agarrada) todo.segundo = todo.m.position }

        Letra { visible: todo.m === null; width: todo.util; text: Sonido.suena ? "Ese programa no dice qué está sonando" : "No hay nada sonando"; color: Tema.tenue; horizontalAlignment: Text.AlignHCenter }
        Rayas { visible: todo.m === null && Sonido.suena; alto: 40; ancho: 6; anchors.horizontalCenter: parent.horizontalCenter }
        Row {
            visible: todo.m !== null
            spacing: 16
            Rectangle {
                width: 116; height: 116; radius: 14
                color: Qt.alpha(Tema.superficie, 0.8)
                Image { id: tapa; anchors.fill: parent; anchors.margins: 4; source: todo.m?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize { width: 232; height: 232 } }
                Icono { visible: tapa.status !== Image.Ready; anchors.centerIn: parent; implicitSize: 56; nombre: DesktopEntries.heuristicLookup(todo.m?.desktopEntry || todo.m?.identity || "")?.icon || "audio-x-generic" }
            }
            Column {
                width: todo.util - 132
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                Letra { width: parent.width; text: todo.m?.trackTitle || todo.m?.identity || ""; fuerte: true; tamano: 17; wrapMode: Text.Wrap; maximumLineCount: 2 }
                Letra { width: parent.width; visible: text; text: todo.m?.trackArtist ?? ""; color: Tema.tenue }
                Letra { width: parent.width; visible: text; text: todo.m?.trackAlbum ?? ""; color: Tema.tenue; tamano: 12 }
                Rayas { alto: 30; ancho: 5; opacity: Sonido.suena ? 1 : 0.35 }
            }
        }
        Column {
            visible: todo.m !== null && todo.m.lengthSupported && todo.m.length > 0
            spacing: 2
            Deslizador {
                id: barra
                property bool agarrada: false
                width: todo.util
                enabled: todo.m?.canSeek ?? false
                valor: todo.m ? todo.segundo / todo.m.length : 0
                onCambiado: v => { agarrada = true; todo.segundo = v * todo.m.length; saltar.restart(); }
                Timer { id: saltar; interval: 150; onTriggered: { todo.m.position = todo.segundo; barra.agarrada = false; } }
            }
            Item {
                width: todo.util; height: 14
                Letra { text: todo.hora(todo.segundo); tamano: 11; color: Tema.tenue }
                Letra { anchors.right: parent.right; text: todo.hora(todo.m?.length ?? 0); tamano: 11; color: Tema.tenue }
            }
        }
        Row {
            visible: todo.m !== null
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            component Tecla: Boton { property string icono; property bool grande; implicitHeight: 40; implicitWidth: grande ? 56 : 40; anchors.verticalCenter: parent?.verticalCenter; Simbolo { nombre: parent.parent.icono; implicitSize: parent.parent.grande ? 22 : 17; tinta: parent.parent.enabled ? Tema.texto : Tema.tenue } }
            Tecla { visible: todo.m?.shuffleSupported ?? false; activo: todo.m?.shuffle ?? false; icono: "media-playlist-shuffle-symbolic"; onTocado: todo.m.shuffle = !todo.m.shuffle }
            Tecla { enabled: todo.m?.canGoPrevious ?? false; icono: "media-skip-backward-symbolic"; onTocado: todo.m.previous() }
            Tecla { grande: true; activo: true; icono: todo.m?.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"; onTocado: todo.m.togglePlaying() }
            Tecla { enabled: todo.m?.canGoNext ?? false; icono: "media-skip-forward-symbolic"; onTocado: todo.m.next() }
            Tecla { visible: todo.m?.loopSupported ?? false; activo: (todo.m?.loopState ?? 0) !== MprisLoopState.None; icono: todo.m?.loopState === MprisLoopState.Track ? "media-playlist-repeat-song-symbolic" : "media-playlist-repeat-symbolic"; onTocado: todo.m.loopState = todo.m.loopState === MprisLoopState.None ? MprisLoopState.Playlist : todo.m.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None }
        }
        Column {
            visible: todo.conLetra && todo.m !== null
            spacing: 6
            readonly property int va: { let i = -1; while (i + 1 < todo.letra.length && todo.letra[i + 1].s <= todo.segundo + 0.2) i++; return i; }
            Letra { visible: text; width: todo.util; text: todo.avisoLetra; color: Tema.tenue; horizontalAlignment: Text.AlignHCenter }
            Repeater {
                model: todo.letra.length ? 5 : 0
                Letra {
                    required property int index
                    readonly property int cual: parent.va + index - 1
                    width: todo.util
                    horizontalAlignment: Text.AlignHCenter
                    text: todo.letra[cual]?.t || " "
                    fuerte: index === 1
                    tamano: index === 1 ? 16 : 13
                    color: index === 1 ? Tema.acento : Tema.tenue
                }
            }
        }
        Row {
            visible: todo.m !== null
            spacing: 6
            Boton { implicitHeight: 32; activo: todo.conLetra; color: activo ? fondoActivo : Qt.alpha(Tema.superficie, encima ? 1 : 0.7); onTocado: Motor.ajustar({ letra: !todo.conLetra }); Letra { text: "Letra" } }
            Repeater {
                model: Sonido.lista.length > 1 ? Sonido.lista : []
                Boton { required property var modelData; implicitHeight: 32; activo: modelData === todo.m; color: activo ? fondoActivo : Qt.alpha(Tema.superficie, encima ? 1 : 0.7); onTocado: Sonido.elegido = modelData.dbusName; Letra { width: Math.min(implicitWidth, 110); text: parent.parent.modelData.identity } }
            }
        }
    }
}
