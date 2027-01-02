# Qué se copió, qué se mejoró y qué no se pudo juntar

★ = es la mejor versión posible y va tal cual. ↑ = se reescribió mejor. ▣ = no se puede juntar; el código original está en `referencias/`.

| | Parte | De dónde | Qué se hizo |
|---|---|---|---|
| ★ | Ventanas en fila, vista general, espacios automáticos, desenfoque | niri (GPL-3.0) | Se usa niri entero como motor, con arreglos propios. Su código está en `motor/niri/` |
| ★ | Cada ventana nueva se queda con la mitad de otra | Idea de Hyprland, `DwindleAlgorithm.cpp` (BSD-3) | Propio: dónde va cada una lo decide `nucleo/src/reparto/` (C++), y niri la pone y la dibuja (`motor/niri/src/layout/dwindle/`). Ahí las ventanas no bajan de un tamaño legible: se dibujan más chicas |
| ★ | Resorte de las animaciones | niri, `src/animation/spring.rs` (deriva de libadwaita, LGPL-2.1+, y RBBAnimation, MIT) | Es la solución exacta de la ecuación. Pasado de Rust a C++ en `nucleo/src/base/resorte.hpp`. Agregado: se convierte en curva para que la interfaz se mueva igual que las ventanas |
| ★ | Catorce íconos de líneas, para donde no está el tema de Ubuntu | Yaru, de Sam Hewitt (CC-BY-SA-4.0) | Van tal cual en `datos/share/icons`, con su licencia en cada archivo. Son los que el tema de GNOME no trae |
| ★ | No guardar contraseñas en el copiado | Klipper (KDE, GPL-2.0+) y Dux (MIT) | Misma regla: `x-kde-passwordManagerHint` |
| ↑ | Comparador del buscador | KRunner, `bitap.h` (LGPL-3.0) | 5,6 veces más rápido (3,5 µs contra 19,5 µs por letra, 75 programas). Tabla de 2 KB en vez de 512 KB. Suma: ignora acentos, iniciales, pesa el uso. A simple vista no se nota: los dos son instantáneos |
| ↑ | Orden por uso | Caelestia, `appdb.cpp` (GPL-3.0); Dux, `Scorer.js` (MIT) | Lo viejo pesa la mitad cada 14 días. Sin base de datos |
| ↑ | Cuentas y conversiones | Idea de KRunner | Motor propio y chico. Sabe menos que el de KDE: no hace ecuaciones. Monedas con open.er-api.com y dolarapi.com |
| ↑ | Cajón oculto | Idea de Hyprland, `SpecialWorkspace.cpp` (BSD-3) | Rehecho para niri, que no lo tiene. Además abre el programa si está cerrado y le da tamaño y lugar |
| ↑ | Dock que se corre | Idea de Dash to Dock, `intellihide.js` (GPL-2.0+) | Se calcula una vez por cada cambio, al instante; el original espera hasta 100 ms entre revisiones |
| ↑ | Historial de copiado | Idea de Dux, `watch.go` (MIT) | Duerme hasta que se copia algo; el original se despierta 10 veces por segundo |
| ↑ | Modo juego | Idea de end-4 (GPL-3.0) | Automático; el original es un botón |
| ↑ | Bloqueo de pantalla | Idea de Dux (MIT) y Caelestia (GPL-3.0) | Si la interfaz se cae, la pantalla sigue tapada y vuelve bloqueada |
| ↑ | Permiso de administrador | Idea de GNOME Shell (GPL-2.0+), Dux y end-4 | Usa el agente de Quickshell |
| ↑ | Panel de control | Idea de GNOME, y de las extensiones Sound Device Chooser, Removable Drive Menu y Caffeine | Todo en un panel; no molestar y no apagar son automáticos al jugar |
| ↑ | Texto y color desde la pantalla | Idea de PowerToys/end-4; Tesseract (Apache-2.0) hace la lectura | Se carga solo al usarlo |
| ↑ | Editar el escritorio con el mouse | Idea del modo de edición de KDE Plasma 6.1, y de las piezas de Noctalia | Propio. Además deja sacar una parte de un menú y ponerla suelta o en la barra |
| ↑ | Captura con recuadro que se ajusta | Idea de GNOME Shell (GPL-2.0+); los números y tapar, de Flameshot | Propia. Suma lupa, video de una zona, texto y color en la misma pantalla |
| ★ | Fondo de pantalla | Propio (`fondo/`). Ideas y fórmulas publicadas: cielo de Hillaire (2020), montañas gastadas y árboles por casilla de Iñigo Quilez, árboles guardados en imagen («impostors», Ryan Brucks), pasto de hojas curvas en matas de Ghost of Tsushima (Wohllaib, GDC 2021), ríos y valles de Braun y Willett (2013) y Barnes (2014), nubes de Schneider (Horizon Zero Dawn, 2015), astros de Paul Schlyter y Meeus, curva de Hable. Datos: estrellas y constelaciones de d3-celestial (BSD-3), mapa de la luna de la NASA (sin derechos de autor). Licencias en `fondo/datos/` | Un lugar nuevo por sesión y cada 3 horas, con el cielo real de esa hora |
| ↑ | Imágenes en el copiado | Idea de Clipboard Indicator (GNOME) | Quedan en memoria, nunca en el disco; 12 como máximo |
| ↑ | Luz nocturna | Idea de GNOME y wlsunset (MIT). Protocolo wlr-gamma-control; fórmula de Tanner Helland | En el motor, sin otro programa |
| ↑ | Efecto "Brasas" | Idea de Burn My Windows (GPL-3.0) | Escrito de cero para niri |
| ↑ | Efecto "Lámpara" al cerrar | Idea de Magic Lamp (KWin) y Compiz alike magic lamp | Cuenta propia. Es al cerrar: niri no minimiza |
| ↑ | Clima y calendario | Idea de OpenWeather (GNOME) | Datos de Open-Meteo, sin cuenta. No se conecta hasta elegir ciudad |
| ↑ | Grabar, notas, cuenta regresiva, indicador de micrófono y pantalla compartida | Idea de los complementos de Noctalia y Dux | wf-recorder (MIT) graba |
| ↑ | Proyectos de VS Code y archivos en el buscador | Idea de los complementos de Noctalia y de KRunner | Se recorre la carpeta al buscar y se olvida a los 5 minutos; no hay un indexador corriendo |
| ↑ | Nombres traducidos de los programas de Ubuntu | Idea de GLib, `gkeyfile.c` (LGPL-2.1-or-later): las claves `X-…-Gettext-Domain` | Traduce gettext, que ya viene con el sistema. También se encuentran por el nombre en inglés |
| ↑ | Fijar y ordenar el dock, tamaño, siempre visible | Idea de Dash to Dock (GPL-2.0+) | |
| ↑ | Rayas del sonido | Idea de cava (MIT), y de las barras de Tide Island, Dux y Caelestia | Análisis propio en C++. Solo escucha si suena algo, y no redibuja si no cambia |
| ↑ | Panel de música | Idea de Media Controls (GNOME), Dux y Caelestia; letras de lrclib.net | La letra no se busca hasta que la pedís |
| ↑ | Vista previa en el dock | Idea de Dash to Panel (GPL-2.0+) y Windows | Las saca el motor en memoria y se borran al cerrar |
| ↑ | Botones de la ventana en la barra | Idea de Unite (GNOME) y Unity | Propio. Sobre la última ventana usada |
| ↑ | Íconos de cada grupo en la barra | Idea de Space Bar (GNOME) y Caelestia | Propio. Además se arrastran de un grupo a otro |
| ↑ | Plantillas para acomodar | Idea de Tiling Shell (GNOME), KWin y Windows 11 | Propio, con órdenes de niri: `nucleo/src/ventanas/grupos.cpp` |
| ↑ | Grupo sin bordes, con islas | Idea de driftwm (GPL-3.0-or-later): la pantalla es una cámara sobre un plano, y las ventanas que van juntas se mueven juntas | Propio: `nucleo/src/ventanas/lienzo.cpp`. Es una forma más de un solo grupo, y la isla lleva nombre. Las órdenes a niri siguen al de ashd (scarecrowgit/niri, GPL-3.0) |
| ↑ | Ordenar por tipo | Idea de Auto Move Windows (GNOME) | Propio. Usa las categorías de cada programa y se deshace |
| ↑ | Clic derecho en el fondo y reloj en el fondo | Idea de KDE, Caelestia y end-4 | Propio |
| ↑ | Globito de avisos, rueda y forzar cierre en el dock | Idea de Dash to Dock (GPL-2.0+) y Force Quit | |
| ↑ | Monitor | Idea de Astra Monitor, TopHat, Vitals, NetSpeed y Plasma | Junta los procesos de cada programa. Cerrar pide confirmar y no deja tocar lo que sostiene el escritorio |
| ↑ | Ventana que te sigue | Idea de niri-float-sticky y niri-pip | |
| ↑ | Marcar y fijar capturas | Idea de Satty, Swappy y Snipaste | "Tapar" es opaco a propósito: lo borroso se puede recuperar |
| ↑ | Leer QR | zbar (LGPL-2.1+) | Se carga solo al usarlo |
| ↑ | Escribir en la vista para buscar | Idea de GNOME Shell (GPL-2.0+) | |
| ↑ | Fondo que cambia solo y colores según el fondo | Idea de Wallpaper Slideshow, User Accent Colors, Dux y end-4 | |
| ↑ | Reabrir al entrar | Idea de nirinit, niri-session-manager y KDE | No guarda lo que queda a medio cerrar al apagar |
| ↑ | Funcionar con Hyprland | Su canal de avisos (BSD-3) | Un traductor: el resto del motor no sabe cuál está abajo |
| ▣ | Ventanas gelatinosas | KWin (GPL-2.0+); Hyprland, `WobbleTransformer` (BSD-3) | Va adentro del motor de ventanas y niri no acepta complementos. Haría falta modificar niri |
| ▣ | Lámpara mágica al minimizar | KWin (GPL-2.0+) | Igual. Se hizo una parecida al cerrar |
| ▣ | Escritorio oculto original | Hyprland (BSD-3) | Usa el interior de Hyprland; reemplazado por el cajón |
| ▣ | Vista de actividades | GNOME Shell (GPL-2.0+) | Depende de Mutter; niri ya trae la suya |

`referencias/` conserva cada licencia y no se compila. El conjunto es GPL-3.0-only porque el comparador de KDE solo permite la versión 3.

`motor/` tiene el código de niri (GPL-3.0-or-later, de Ivan Molodetskikh y colaboradores) y de xwayland-satellite (MPL-2.0, de Shawn Wallace y colaboradores), con su licencia en cada carpeta. Horyzon le agrega a niri acercarse, los cuadros, la espiral, los grupos sin bordes y recibir varias órdenes en un solo pedido, y al otro arrastrar, agrandar, minimizar y un arreglo para que pegar no quede esperando. Los archivos del segundo siguen siendo MPL-2.0, también lo que les cambiamos. De qué commit salió cada uno: `motor/README.md`. Qué cambiamos: `motor/traer niri` y `motor/traer xwayland-satellite`.
