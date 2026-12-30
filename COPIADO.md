# Qué se copió, qué se mejoró y qué no se pudo juntar

★ = es la mejor versión posible y va tal cual. ↑ = se reescribió mejor. ▣ = no se puede juntar; el código original está en `referencias/`.

| | Parte | De dónde | Qué se hizo |
|---|---|---|---|
| ★ | Ventanas en fila que no se achican, vista general, espacios automáticos, desenfoque | niri (GPL-3.0) | Se usa niri entero como motor, sin tocarlo |
| ★ | Resorte de las animaciones | niri, `src/animation/spring.rs` (deriva de libadwaita, LGPL-2.1+, y RBBAnimation, MIT) | Es la solución exacta de la ecuación. Pasado de Rust a C++ en `nucleo/src/resorte.hpp`. Agregado: se convierte en curva para que la interfaz se mueva igual que las ventanas |
| ★ | No guardar contraseñas en el copiado | Klipper (KDE, GPL-2.0+) y Dux (MIT) | Misma regla: `x-kde-passwordManagerHint` |
| ↑ | Comparador del buscador | KRunner, `bitap.h` (LGPL-3.0) | 5,6 veces más rápido (3,5 µs contra 19,5 µs por letra, 75 programas). Tabla de 2 KB en vez de 512 KB. Suma: ignora acentos, iniciales, pesa el uso. A simple vista no se nota: los dos son instantáneos |
| ↑ | Orden por uso | Caelestia, `appdb.cpp` (GPL-3.0); Dux, `Scorer.js` (MIT) | Lo viejo pesa la mitad cada 14 días. Sin base de datos |
| ↑ | Cuentas y conversiones | Idea de KRunner | Motor propio y chico. Sabe menos que el de KDE: no hace monedas ni ecuaciones |
| ↑ | Cajón oculto | Idea de Hyprland, `SpecialWorkspace.cpp` (BSD-3) | Rehecho para niri, que no lo tiene. Además abre el programa si está cerrado y le da tamaño y lugar |
| ↑ | Dock que se corre | Idea de Dash to Dock, `intellihide.js` (GPL-2.0+) | Se calcula una vez por cada cambio, al instante; el original espera hasta 100 ms entre revisiones |
| ↑ | Historial de copiado | Idea de Dux, `watch.go` (MIT) | Duerme hasta que se copia algo; el original se despierta 10 veces por segundo |
| ↑ | Modo juego | Idea de end-4 (GPL-3.0) | Automático; el original es un botón |
| ▣ | Ventanas gelatinosas | KWin (GPL-2.0+); Hyprland, `WobbleTransformer` (BSD-3) | Va adentro del motor de ventanas y niri no acepta complementos. Haría falta modificar niri |
| ▣ | Lámpara mágica al minimizar | KWin (GPL-2.0+) | Igual. Además niri no minimiza |
| ▣ | Escritorio oculto original | Hyprland (BSD-3) | Usa el interior de Hyprland; reemplazado por el cajón |
| ▣ | Vista de actividades | GNOME Shell (GPL-2.0+) | Depende de Mutter; niri ya trae la suya |

`referencias/` conserva cada licencia y no se compila. El conjunto es GPL-3.0-only porque el comparador de KDE solo permite la versión 3.
