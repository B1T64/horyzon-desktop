// SPDX-License-Identifier: GPL-3.0-only
// Anotar. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick

QtObject {
    readonly property var cosas: ({
        notas: { c: "anotar", n: "Notas", i: "accessories-text-editor-symbolic", panel: "notas", partes: ["cuaderno"] },
        cuaderno: { c: "anotar", n: "Cuaderno", i: "notes-app-symbolic", tarjeta: "Papel", escribe: true },
        tareas: { c: "anotar", n: "Lista de tareas", i: "checkbox-checked-symbolic", tarjeta: "Tareas", escribe: true },
        nota: { c: "anotar", n: "Papelito", i: "document-new-symbolic", tarjeta: "Papelito", sinVidrio: true, varias: true, soloSuelta: true, escribe: true }
    })
}
