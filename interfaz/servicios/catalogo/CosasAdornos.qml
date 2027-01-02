// SPDX-License-Identifier: GPL-3.0-only
// Adornos. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick

QtObject {
    readonly property var cosas: ({
        foto: { c: "adornos", n: "Foto", i: "image-x-generic-symbolic", tarjeta: "Foto", sinVidrio: true, varias: true, soloSuelta: true },
        separador: { c: "adornos", n: "Rayita que separa", i: "view-more-symbolic", barra: "BarraSeparador", varias: true, soloBarra: true },
        espacio: { c: "adornos", n: "Espacio vacío", i: "format-indent-more-symbolic", barra: "BarraEspacio", varias: true, soloBarra: true },
        etiqueta: { c: "adornos", n: "Un texto", i: "insert-text-symbolic", tarjeta: "Etiqueta", sinVidrio: true, varias: true, soloSuelta: true, escribe: true, tinta: "texto", op: [{ k: "tamano", n: "Tamaño", l: [{ v: 40, t: "Mediano" }, { v: 20, t: "Chico" }, { v: 28, t: "Algo chico" }, { v: 64, t: "Grande" }, { v: 110, t: "Enorme" }] }, { k: "letra", n: "Letra", l: [{ v: "", t: "Normal" }, { v: "fina", t: "Fina" }, { v: "gruesa", t: "Gruesa" }] }, { k: "lado", n: "Renglones", l: [{ v: "izquierda", t: "A la izquierda" }, { v: "medio", t: "Al medio" }, { v: "derecha", t: "A la derecha" }] }] },
        frase: { c: "adornos", n: "Refrán del día", i: "user-bookmarks-symbolic", tarjeta: "Frase", tinta: true, op: [{ k: "tamano", n: "Letra", l: [{ v: 18, t: "Normal" }, { v: 14, t: "Chica" }, { v: 26, t: "Grande" }] }] },
        planta: { c: "adornos", n: "Una planta que crece", i: "emoji-nature-symbolic", tarjeta: "Planta", sinVidrio: true, varias: true, soloSuelta: true, tinta: true, op: [{ k: "clase", n: "Cuál", l: [{ v: "arbol", t: "Arbolito" }, { v: "flores", t: "Flores" }] }] },
        estrellas: { c: "adornos", n: "Las estrellas de ahora", i: "starred-symbolic", tarjeta: "Estrellas", sinVidrio: true, tinta: true, op: [{ k: "nombres", n: "Nombres", l: [{ v: "si", t: "Se ven" }, { v: "no", t: "No se ven" }] }] },
        pendulo: { c: "adornos", n: "Péndulo doble", i: "content-loading-symbolic", tarjeta: "Pendulo", tinta: true, op: [{ k: "dura", n: "Cuánto se mueve", l: [{ v: 30, t: "Medio minuto" }, { v: 10, t: "10 segundos" }, { v: 120, t: "Dos minutos" }] }] }
    })
}
