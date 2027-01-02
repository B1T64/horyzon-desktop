// SPDX-License-Identifier: GPL-3.0-only
// Hace contraseñas al azar de verdad: los números salen del sistema (/dev/urandom), no de Math.random, que se puede adivinar.
// No se guarda en ningún lado, y al copiarla no queda en el portapapeles de Horyzon.
import QtQuick
import Quickshell.Io
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    property string clave
    property bool copiada: false
    readonly property int largo: o.largo ?? 16
    // Sin las que se confunden entre sí: l, I, 1, O, 0.
    readonly property string letras: "abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789" + (o.signos === "no" ? "" : "-_.,:;+*=!?#$%&@")
    readonly property int valores: 256 // los que puede tomar un byte
    // Los bytes que quedan afuera de un múltiplo justo se tiran: si no, las primeras letras saldrían más.
    function armar(bytes: var): void { const n = letras.length, tope = valores - valores % n; clave = bytes.filter(b => b < tope).slice(0, largo).map(b => letras[b % n]).join(""); copiada = false; }
    onLetrasChanged: azar.running = true
    onLargoChanged: azar.running = true
    Component.onCompleted: azar.running = true
    width: 270
    spacing: 8
    Process { id: azar; command: ["od", "-An", "-v", "-N256", "-tu1", "/dev/urandom"]; stdout: StdioCollector { onStreamFinished: raiz.armar(text.trim().split(/\s+/).map(Number)) } }
    Letra { width: raiz.width; text: raiz.clave; wrapMode: Text.WrapAnywhere; tamano: 18; font.family: "monospace"; color: raiz.tinta }
    Row {
        spacing: 6
        Boton { implicitHeight: Tema.altoBoton; activo: true; onTocado: { Motor.pedir("copiar", { texto: raiz.clave, secreto: true }); raiz.copiada = true; } Row { spacing: Tema.juntas; Simbolo { nombre: raiz.copiada ? "object-select-symbolic" : "edit-copy-symbolic" } Letra { text: raiz.copiada ? "Copiada" : "Copiar" } } }
        Boton { implicitHeight: Tema.altoBoton; relleno: true; seguido: true; onTocado: azar.running = true; Letra { text: "Otra" } }
    }
}
