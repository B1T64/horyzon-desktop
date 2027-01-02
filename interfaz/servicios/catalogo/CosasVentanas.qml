// SPDX-License-Identifier: GPL-3.0-only
// Ventanas y menús. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick
import qs.servicios

QtObject {
    readonly property var cosas: ({
        vista: { c: "ventanas", n: "Ver todas las ventanas", i: "view-grid-symbolic", activa: () => Motor.vista, f: () => Motor.pedir("vista") },
        grupos: { c: "ventanas", n: "Escritorios", i: "view-paged-symbolic", barra: "BarraGrupos" },
        botones: { c: "ventanas", n: "Minimizar, agrandar y cerrar", i: "window-close-symbolic", barra: "BarraVentana" },
        titulo: { c: "ventanas", n: "Nombre de la ventana", i: "format-text-plaintext-symbolic", barra: "BarraTitulo", panel: "acomodar" },
        cajon: { c: "ventanas", n: "Programas que bajan", i: "go-down-symbolic", barra: "BarraCajon" },
        bandeja: { c: "ventanas", n: "Íconos de los programas", i: "view-more-symbolic", barra: "BarraBandeja" },
        indicadores: { c: "ventanas", n: "Avisitos: micrófono, grabando…", i: "dialog-information-symbolic", barra: "BarraIndicadores" },
        control: { c: "ventanas", n: "Panel de control", i: "preferences-system-symbolic", panel: "control", partes: ["red", "bluetooth", "nomolestar", "luz", "cafe", "energia", "volumen", "reproductor", "usb", "captura", "copiartexto", "copiarcolor", "grabar", "notas", "atajos", "ajustes", "bloquear", "prendida"] },
        avisos: { c: "ventanas", n: "Avisos", i: "mail-unread-symbolic", tarjeta: "ListaAvisos", dato: () => Avisos.lista.length || "" },
        acomodar: { c: "ventanas", n: "Acomodar", i: "view-dual-symbolic", panel: "acomodar" },
        ordenar: { c: "ventanas", n: "Ordenar todo por tipo", i: "view-list-bullet-symbolic", f: () => Motor.pedir("ordenar") },
        reabrir: { c: "ventanas", n: "Volver a abrir", i: "edit-undo-symbolic", f: () => Motor.pedir("reabrir") }
    })
}
