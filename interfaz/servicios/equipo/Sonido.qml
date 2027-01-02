// SPDX-License-Identifier: GPL-3.0-only
// Qué está sonando, y las rayas que lo dibujan. El motor escucha solo si algo suena y la barra está a la vista.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.servicios

Singleton {
    id: raiz
    readonly property var nada: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var rayas: nada // de graves a agudos
    readonly property int rayaLlena: 24 // las manda de 0 a esto (nucleo/src/equipo/sonido.cpp)
    readonly property bool suena: rayas.some(x => x > 0)
    property string elegido: ""
    readonly property var lista: Mpris.players.values
    readonly property var musica: lista.find(m => m.dbusName === elegido) ?? lista.find(m => m.isPlaying) ?? lista[0] ?? null

    PwNodeLinkTracker { id: lazos; node: Pipewire.defaultAudioSink }
    PwObjectTracker { objects: [...lazos.linkGroups] }
    readonly property bool hayAlgo: [...lazos.linkGroups].some(g => g.state === PwLinkState.Active)
    readonly property bool escuchar: hayAlgo && (Motor.ajustes.rayas ?? true) && !Motor.completa && !Motor.bloqueado
    onEscucharChanged: { Motor.pedir("oir", { dato: escuchar ? "si" : "no" }); if (!escuchar) rayas = nada; }
    // Todo lo demás lee estas copias y no a Pipewire directo: al irse un aparato, Quickshell 0.3.2 lo borra y por un instante lo sigue dando como elegido; leerlo ahí tira la barra. Lo cuida `sincaida`.
    readonly property var parlante: Pipewire.defaultAudioSink
    readonly property var micro: Pipewire.defaultAudioSource
    readonly property var microPedido: Pipewire.preferredDefaultAudioSource
    // Si cambia el parlante, hay que escuchar el nuevo.
    onParlanteChanged: if (escuchar) { Motor.pedir("oir", { dato: "no" }); Motor.pedir("oir", { dato: "si" }); }
    Connections { target: Motor; function onEmpezo(): void { if (raiz.escuchar) Motor.pedir("oir", { dato: "si" }); } }
}
