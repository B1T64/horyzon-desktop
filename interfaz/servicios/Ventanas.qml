// SPDX-License-Identifier: GPL-3.0-only
// Qué se puede hacer con un programa y sus ventanas: lo mismo en el dock y en el buscador.
// Vive acá y no en el panel: al abrirse el menú el buscador ya se fue, y sus funciones con él.
pragma Singleton
import Quickshell

Singleton {
    property real senalada: 0 // real: en Hyprland el número no entra en int. Es la del ícono que se tocó en la barra: "Acomodar" es para esa, y no para la que está en uso
    function opciones(ventanas: var): var {
        const todas = que => () => ventanas.forEach(v => Motor.pedir(que, { id: v.id }));
        return [
            { t: ventanas.length > 1 ? "Cerrar todas" : "Cerrar", i: "window-close-symbolic", f: todas("cerrar") },
            { t: "Forzar cierre (si no responde)", i: "process-stop-symbolic", peligro: true, f: todas("forzar") }];
    }
    // El menú de un programa, abierto o cerrado, donde está el mouse. Falso si no es un programa.
    function menu(programa: string, donde: point, pantalla: var): bool {
        if (!programa) return false;
        const suyas = Motor.ventanas.filter(v => v.aplicacion === programa), abrir = () => Motor.pedir("abrir", { id: programa });
        Motor.menu = { pantalla, x: donde.x, y: donde.y, lista: [
            { t: suyas.length ? "Ventana nueva" : "Abrir", i: "window-new-symbolic", f: abrir },
            Diseno.opcionFijar(programa),
            ...(suyas.length ? opciones(suyas) : [])] };
        return true;
    }
}
