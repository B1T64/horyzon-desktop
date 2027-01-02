// SPDX-License-Identifier: GPL-3.0-only
// Carpetas. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick
import Quickshell
import qs.servicios

QtObject {
    readonly property var cosas: ({
        escritorio: { c: "carpetas", n: "Escritorio", i: "user-desktop-symbolic", carpeta: "DESKTOP" },
        descargas: { c: "carpetas", n: "Descargas", i: "folder-download-symbolic", carpeta: "DOWNLOAD" },
        documentos: { c: "carpetas", n: "Documentos", i: "folder-documents-symbolic", carpeta: "DOCUMENTS" },
        imagenes: { c: "carpetas", n: "Imágenes", i: "folder-pictures-symbolic", carpeta: "PICTURES" },
        videos: { c: "carpetas", n: "Videos", i: "folder-videos-symbolic", carpeta: "VIDEOS" },
        cmusica: { c: "carpetas", n: "Música", i: "folder-music-symbolic", carpeta: "MUSIC" },
        personal: { c: "carpetas", n: "Carpeta personal", i: "go-home-symbolic", f: () => Motor.correr(["xdg-open", Quickshell.env("HOME")]) },
        papelera: { c: "carpetas", n: "Papelera", i: "user-trash-symbolic", f: () => Motor.correr(["xdg-open", "trash:///"]) }
    })
}
