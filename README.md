# Horyzon: Window Manager y escritorio para Linux

[![CI](https://github.com/B1T64/horyzon-desktop/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/B1T64/horyzon-desktop/actions/workflows/ci.yml)

Acomoda las ventanas y dibuja todo lo demás: barra, menús, avisos, bloqueo y fondos. Cómodo con mouse, ordenado y que no molesta mientras jugás. Usa [niri](https://github.com/YaLTeR/niri) para las ventanas y [Quickshell](https://quickshell.org) para dibujar.

![Horyzon](vista%20previa.png)

![Rayas del sonido y panel de música](vista%20previa%20novedades.png)

![El fondo propio: cada sesión dibuja otro lugar, con el cielo real de esa hora](vista%20previa%20fondos.jpg)

## Instalar

Para **Ubuntu 26.04**, **Linux Mint 27** o **Arch Linux**, de 64 bits. Abrí una terminal, pegá esto y apretá Enter:

```sh
curl -fsSL https://raw.githubusercontent.com/B1T64/horyzon-desktop/main/obtener.sh | bash
```

Cuando diga `LISTO`, cerrá sesión y, antes de poner la contraseña, elegí **Horyzon**: en Ubuntu, con la rueda de abajo a la derecha; en Mint, con el ícono a la derecha de tu nombre; en Arch depende de tu pantalla de ingreso, y si no tenés ninguna, escribí `niri-session` en la consola. Tu escritorio de siempre queda en esa misma lista, y también **Niri**, que abre lo mismo y sirve de salida si algo falla.

- El mismo comando lo actualiza a la última versión publicada; lo nuevo se ve al volver a entrar. `horyzon version` dice cuál tenés, y [CAMBIOS.md](CAMBIOS.md) qué trajo cada una. Para sacarlo: `~/.local/share/horyzon-desktop/instalar.sh sacar` (tus ajustes y los programas instalados quedan; pide la contraseña solo para sacar «Horyzon» de la pantalla de ingreso, y si no la ponés te dice qué falta).
- Si ya lo usabas, la PC sigue entrando por Niri hasta que elijas **Horyzon** una vez. Es el mismo escritorio: cambia el nombre de la lista.
- Si la versión nueva no compila, queda la que andaba. Para volver a la anterior, sin internet: `~/.local/share/horyzon-desktop/obtener.sh volver`. Vuelve el código de Horyzon y se compila de nuevo; niri, Quickshell y los demás paquetes no cambian de versión.
- Para probar lo que todavía no se publicó: bajá `obtener.sh` y corrélo con `HORYZON_VERSION=main`. Las `-rc` tampoco le llegan a nadie solas.
- **Qué se probó de verdad:** en Ubuntu se usa todos los días. En Mint y en Arch nadie lo usó todavía con una pantalla: cada cambio se prueba solo, en GitHub, en un sistema recién creado. En Arch se instala, se abre el escritorio, se actualiza y se saca; en Mint, lo mismo sin abrirlo. Mint 22 no: su base no tiene Qt ni niri nuevos.
- **En Arch**, si falta algún programa se actualiza el sistema entero (`pacman -Syu`), porque agregar uno solo con la lista nueva puede romperlo. Lo avisa y espera 10 segundos antes de empezar. Si no falta nada, no lo toca. Todo sale de los repositorios oficiales. Los íconos son los de GNOME, porque Yaru no está. Ahí, tres contraseñas mal puestas traban la cuenta 10 minutos, también en la pantalla bloqueada, que lo dice. No instala nada para la red ni el sonido de los programas: usa lo que ya tengas (NetworkManager y PipeWire).
- Los que se basan en Arch (CachyOS, EndeavourOS, Manjaro) no están probados: el comando lo dice y no toca nada. SteamOS no se puede: su sistema es de solo lectura.
- Nadie firma las versiones: se confía en GitHub y en el PPA. Git comprueba que lo bajado esté entero, y si la historia del repo fue reescrita, la actualización no la toma.
- Qué hace: instala estos paquetes ([Ubuntu y Mint](datos/paquetes.txt), [Arch](datos/paquetes-arch.txt)) y compila Horyzon en tu carpeta. En Ubuntu y Mint agrega además el PPA [duxlabs/dux-repo](https://launchpad.net/~duxlabs/+archive/ubuntu/dux-repo), de donde salen niri y Quickshell. El guion entero está en [obtener.sh](obtener.sh).
- Opcional: `~/.local/share/horyzon-desktop/construir-motor.sh` compila niri con los arreglos de Horyzon (`motor/`), por ahora solo en Ubuntu y Mint. Sin eso anda, pero no se puede acercar ni elegir la espiral, una ventana que no acepta ser chica empuja a las otras afuera de la pantalla, y arrastrar ventanas de programas X11 y algunos cuadros de guardar funcionan peor. Se usa desde la próxima vez que entres, y hay que repetirlo después de actualizar.
- Es nuevo y lo usa poca gente: lo que falta probar está en los [issues](https://github.com/B1T64/horyzon-desktop/issues).

### Publicar una versión

1. En `CAMBIOS.md`, sacarle "(sin publicar)" al título de arriba. En palabras de quien lo usa: qué nota distinto, no qué archivo cambió.
2. Con la CI de `main` en verde, desde ese commit: `git tag -a v0.1.0 -m "Horyzon 0.1.0" && git push origin v0.1.0`. Desde ahí le llega a todos.
3. Para lo siguiente, otro título arriba con "(sin publicar)".

- El número del medio sube cuando hay algo nuevo; el último, cuando solo se arregla.
- Una etiqueta publicada no se mueve ni se borra: el que ya la tiene recibe ERROR hasta la siguiente. Si salió mal, se publica otra con número más alto.
- `obtener.sh` es lo único que se baja de `main` y no de la versión: un cambio ahí le llega a todos al subirlo, y tiene que andar con la última publicada.
- Mientras no haya ninguna etiqueta, se baja lo último de `main`, como antes.

## Partes

- `nucleo/`: motor en **C++23**. Escucha a niri o Hyprland, busca, calcula, guarda lo copiado y maneja el cajón. Duerme hasta que pasa algo. En `src/`, el motor y los ajustes, y adentro:
  - `ventanas/`: qué hay abierto y dónde, las órdenes a niri o Hyprland, acomodar, el cajón y las miniaturas.
  - `buscar/`: programas, archivos y cuentas. `equipo/`: sonido, luz nocturna, copiado y lo que gasta la PC. `base/`: lo que usan todos.
  - `pruebas/unidades/` tiene las pruebas, un archivo por tema.
- `interfaz/`: barra, dock, buscador, avisos y copiado en **QML**. Solo dibuja; se eligió porque lo dibuja la placa de video y porque es lo que usan Dux y Caelestia. Adentro:
  - `pantalla/`: lo que está siempre (barra, dock, fondo) y la edición. `paneles/`: lo que se abre y se cierra. `captura/`. `seguridad/`: bloqueo, permisos y salir.
  - `piezas/barra/` y `piezas/tarjetas/`: lo que se agrega a la barra y al escritorio. `componentes/`: botones, letras y demás para armar lo anterior.
  - `servicios/`: los datos de los que tira todo (el motor, los colores, el catálogo de piezas); en `servicios/equipo/`, batería, red, sonido, clima.
- Ningún archivo propio pasa de 500 líneas. Uno nuevo va en la carpeta de su tema; si no hay, se crea una.
- `niri/horyzon.kdl` y `hyprland/horyzon.conf`: configuración de cada motor. `datos/ajustes.json`: valores de fábrica. Lo de cada persona va en `~/.config/horyzon/`: `ajustes.json` (lo escribe la ventana Ajustes) `pc.kdl` (pantalla, teclado, cursor), `hyprland-pc.conf` (lo mismo, para Hyprland) y `niri.kdl` (lo escribe el motor con lo que elegís). Para usar Hyprland hay que instalarlo aparte y sumar `hyprland/horyzon.conf` a su configuración con `source`: `instalar.sh` no lo hace.
- `motor/`: el código de niri y del traductor de programas X11, de sus autores, con lo nuestro adentro. De dónde salió cada uno está en [`motor/README.md`](motor/README.md); `motor/traer niri` muestra qué cambiamos y `motor/traer niri v27.05` trae una versión nueva. `./construir-motor.sh` lo compila en `bin/` sin tocar el sistema. En `parches/` están los dos lanzadores. Si el niri propio no llega a mostrar la barra, la vez siguiente arranca el del sistema.
- `complementos/`: cómo hacer piezas de la barra, con ejemplos en C++, Python y Lua. Las maneja `nucleo/src/complementos/`.
- `fondo/`: el fondo de pantalla propio. `lugar.hpp` decide qué lugar, qué clima y hacia dónde se mira (con los astros de `astros.hpp`), `climas.hpp` tiene los datos de los 12 lugares y los 7 climas (ahí se agrega uno nuevo), `plantas.hpp` arma los árboles y el pasto, `erosion.hpp` gasta las montañas con lluvia, `placa.hpp` maneja la placa, `horizonte.cpp` saca la foto e `imagen.hpp` la guarda; `dibujo/` son los sombreadores (`escena.glsl` suma a los otros con `//+ nombre`); `datos/`, estrellas, constelaciones y el mapa de la luna. Las seis fotos `.jpg` son el repuesto (`./fondo/crear.sh` las rehace). Necesita una placa con OpenGL ES 3.0; si no hay, quedan las fotos.
- `COPIADO.md`: qué salió de dónde. `referencias/`: código que no se pudo juntar.

## Uso

La primera vez que entrás, una tarjeta muestra cuatro cosas que se hacen con el mouse. Se va con un clic y no vuelve.

| Mouse | Teclado | Hace |
|---|---|---|
| Lupa | Windows+Espacio | Abrir, calcular, convertir |
| Íconos de Discord, Spotify y Terminal | Windows+D, M, T | Bajan y se esconden |
| Botones al lado de los grupos | | Minimizar, agrandar y cerrar la ventana actual |
| Título de la ventana | Windows+O (cuadros) | Acomodar: ancho, plantillas para todas, que flote, que te siga, pantalla completa, cerrarla, llevarla a otro grupo. La rueda pasa de ventana; clic del medio la cierra |
| Íconos de cada grupo | Windows+1 a 4 | Clic va a la ventana; arrastrar el ícono la lleva a otro grupo; la rueda cambia de grupo; clic derecho la acomoda o la cierra, y clic del medio la cierra |
| Clic derecho en un programa abierto del buscador | | Cerrarlo, o a la fuerza si no responde. Con un juego a pantalla completa: tecla Windows y clic derecho en su ícono, arriba |
| Clic derecho en un archivo del buscador | | Abre la carpeta donde está |
| Clic derecho en un grupo de la barra | | Ponerle nombre, recordar qué programas tiene y después abrir de una los que falten. Nunca los abre solo |
| Acomodar → Ordenar todo | Windows+Mayús+O | Un grupo por tipo: programar, internet, multimedia, juegos. Se puede deshacer |
| Clic derecho en el fondo | | Editar el escritorio, volver a abrir lo cerrado, acomodar, ordenar todo, otro fondo, terminal, archivos, captura, ajustes |
| Clic derecho → Editar el escritorio | Windows+Mayús+E | Se van las ventanas y se mueve todo con el mouse: la barra (arriba, abajo o donde sea), cada ícono, y las partes de cada menú, que se abren con un clic. Clic derecho en un lugar vacío agrega cosas, por categoría. Las tarjetas se ven ahí como van a quedar. La rueda agranda, el tacho saca, Ctrl+Z deshace y Esc sale |
| Volver a abrir | Windows+Z | El último programa que cerraste |
| Botón minimizar | Windows+G | Guarda la ventana; vuelve desde el dock |
| Portapapeles | Windows+C | Lo último copiado |
| Reloj | Windows+N | Avisos, calendario, clima y cuenta regresiva |
| Parlante | | Sonido: volumen, por dónde sale, cada programa y micrófono. Rueda: volumen. Clic derecho: callar |
| Engranaje | Windows+A | Panel de control: red, bluetooth, volumen, música, USB, luz nocturna, no molestar, que no se apague la pantalla, energía |
| Panel → Ajustes | | Fondo y cada cuánto cambia, colores (también sacados del fondo), efectos, dock, rayas, que entren todas las ventanas, reabrir lo que tenías, bloqueo, luz nocturna, mouse y teclado, ciudad del clima |
| Panel → Bloquear | Windows+L | Bloquea; solo, a los 5 minutos (jugando, no) |
| Panel → Copiar texto / color | Windows+Mayús+T / C | Copia letras de cualquier parte de la pantalla, o un color |
| Panel → Grabar | Windows+Mayús+R | Graba en Videos la zona o la pantalla que elijas, con el sonido pero sin el micrófono; otra vez, para |
| Panel → Notas | Windows+W | Bloc de notas que se guarda solo |
| Clic derecho en el dock | | Ventana nueva (también con clic del medio), fijar, quitar, poner en el cajón, cerrar, y forzar si no responde |
| Panel → Atajos | Windows+F1 | Lista de atajos |
| Cuadraditos | Windows | Todas las ventanas. Si escribís ahí, busca |
| Doble clic de la rueda en una ventana | Windows+Mayús+A | Acercarse a esa ventana hasta que se lea; otra vez, volver. Ya cerca, Windows+flechas va a la de al lado |
| Ctrl+Windows y clic mantenido | | Ya de cerca, mueve el escritorio. Con la rueda, más o menos cerca. De lejos no hace nada: acercar es solo con el doble clic o el atajo |
| Clic derecho en el grupo, en la barra → Sin bordes | | Ese grupo pasa a ser un plano más grande que la pantalla; los demás siguen igual. Elegir otra forma lo saca |
| Sin bordes: arrastrar lo vacío, o Ctrl+Windows y arrastrar | Windows+flechas | Mover la vista. Arrastrar nunca acerca ni aleja |
| Sin bordes: Ctrl+Windows y la rueda | Windows+Inicio | Alejarse y volver. Inicio, o el doble clic de la rueda en lo vacío, muestra todo; otra vez, vuelve |
| Sin bordes: clic derecho en lo vacío | | Hacer una isla con lo que se ve: un recuadro con nombre. Arrastrando el nombre se mueve entera; con clic derecho se cambia o se deshace |
| | Alt+Tab | Cambiar de ventana, solo entre las de este escritorio. Con la A, entre todas |
| | Alt+la tecla de arriba de Tab | Cambiar entre las ventanas del mismo programa; con Mayús, para el otro lado. Solo con niri |
| | Windows+Tab | Ir al escritorio anterior y volver |
| Windows y la rueda | Ctrl+Alt+izquierda o derecha | Escritorio de al lado |
| Nombre de la canción | Windows+P | Lo que suena: tapa, avanzar, letra. Clic del medio pausa, derecho pasa a la siguiente |
| Rayas al lado del volumen | | Dibujan lo que suena; aparecen y se van solas |
| Procesador, memoria y grados | Windows+X | Qué gasta la PC, y cerrar lo que sobra |
| Quedarse sobre un ícono del dock | | Vista previa de sus ventanas; la rueda pasa de una a otra, y la cruz o el clic del medio la cierra |
| | Windows+S | La ventana te sigue a todos los espacios. El video flotante del navegador lo hace solo |
| | ImprPant | Captura: el recuadro se mueve y se cambia de tamaño desde las puntas y los lados. Foto (zona, ventana o pantalla), video (zona o pantalla), texto o color. Enter saca, Ctrl+C solo copia. Con Mayús, toda la pantalla; con Alt, la ventana |
| Aviso de una captura | | Dibujar (flecha, lápiz, números, texto, tapar…), Fijar en pantalla o verla en la carpeta |
| | Windows+coma o punto, Windows+J | Juntar con la de la izquierda o la de la derecha (o separarlas), y verlas como pestañas |
| | Windows+flechas | Ir a la ventana de al lado; con Mayús, moverla |
| | Windows+F, V, R | Agrandar la ventana, soltarla para que flote, cambiarle el ancho. Con Mayús+F, pantalla completa |
| | Windows+Q o Alt+F4 | Cerrar la ventana |
| | Windows+Mayús+1 a 4 | Llevar la ventana a ese escritorio |
| | Windows+Enter, E, B | Terminal, archivos, navegador |
| Botón de apagado | Windows+Esc | Bloquear, suspender, cerrar sesión, reiniciar o apagar |
| Íconos de los programas (Steam, Discord…) | | Clic lo abre; clic derecho, su menú |
| Avisitos en la barra | | Salen solos: grabando, micrófono en uso, alguien mirando la pantalla, batería, cuenta regresiva |

En Arch, Hyprland todavía no: trae la 0.57, y la configuración de Horyzon llega hasta la 0.56.

Con Hyprland no van: la vista de todas las ventanas (se abre el buscador), las vistas previas, capturar una ventana sola, el doble clic de la rueda (en su lugar, tecla Windows y clic de la rueda), Ctrl+Windows, Alt con la tecla de arriba de Tab, ponerle nombre a un grupo, Windows+coma o punto, Windows+R, y Mayús o Alt con ImprPant.

Si queda poca memoria, avisa y ofrece cerrar lo que más ocupa.

En Ajustes, Pantalla, se elige el tamaño de las cosas, la resolución y las veces por segundo de cada monitor. El cambio vuelve solo a los 15 segundos si no decís que se ve bien, o antes con Escape. Por ahora, solo con niri.

En Mouse y teclado: velocidad, aceleración, rueda al revés, para zurdos y el idioma del teclado, que se busca por su nombre. En una notebook también el panel táctil: velocidad, tocar para hacer clic, hacia dónde va la página y que quede quieto mientras escribís; de fábrica, como en Ubuntu. Se aplica al momento. Mientras no elijas nada manda tu `pc.kdl`; lo que elijas del mouse reemplaza entera su sección `mouse`, porque niri no las mezcla, y «Olvidar» vuelve a la tuya. También solo con niri.

En Ajustes, Llevarme mi escritorio, **Guardar** deja lo que acomodaste en un archivo `.horyzon` y **Traer** lo pone en otra PC. No van la foto de fondo propia, las fotos del escritorio, las pantallas, el mouse y el teclado, el tiempo de bloqueo ni los atajos que escribiste en `pc.kdl`. Lo que escribiste en las piezas (notas, tareas, fechas, ciudad) va solo si lo elegís. El de otra persona se puede abrir: no trae programas para ejecutar, y las piezas hechas por otros piden permiso de nuevo.

Si pedís cerrar una ventana y el programa no contesta en 5 segundos, sale un aviso con Forzar y Esperar. No sale si está preguntando si guardar, y nunca se fuerza solo. También anda con programas X11.

Piezas de la barra hechas por otros: un programa chico puede mostrar un ícono y un texto en la barra, y enterarse cuando lo tocás. Corre encerrado: no ve tus archivos, tus ventanas ni internet; si necesita un dato de un sitio, lo baja Horyzon y solo de la dirección que aceptaste. Antes de correr pide permiso, y si cambia, lo pide de nuevo. Si se cuelga o se cae, la barra sigue, y a la tercera falla queda apagado. Se puede escribir en cualquier lenguaje: vienen ejemplos en C++ (el dólar), Python (la brecha con el oficial) y Lua (el euro). Cómo hacer uno está en `complementos/README.md`. Donde el sistema no deja encerrar programas (Ubuntu 24.04 tal como viene) no corren, y se avisa.

El botón Todos del buscador, o Tab, muestra todos los programas de la A a la Z. También encuentra archivos, proyectos de VS Code, busca en la web y cambia monedas ("100 usd a pesos", con el blue). "Copiar texto" también lee códigos QR.

Se conecta a internet solo para: el clima si elegís ciudad, la tabla de monedas si escribís una (nunca el monto) o si agregás la pieza Dólar, la letra de una canción si la pedís (manda título y artista), la tapa de lo que suena, si el reproductor da una dirección de internet, y lo que pide cada pieza de la barra hecha por otro, si la aceptaste: solo las direcciones que mostró al pedir permiso, tal cual. Lo de las piezas está en `nucleo/src/complementos/` y lo demás, menos la tapa, en `interfaz/servicios/equipo/Red.qml`.

`./construir.sh` compila y prueba; `./instalar.sh` lo deja listo para tu usuario y `./instalar.sh sacar` lo quita. `bash pruebas/todas.sh` corre todo en una pantalla invisible con programas falsos; necesita los programas que instala `.github/ci/preparar.sh` (sway, foot, wtype, grim, bubblewrap…).

Controles de calidad, como targets de CMake (`cmake --build .trabajo/obra --target calidad` corre todos menos `difuso`; todos fallan si encuentran algo):

| Target | Qué busca |
|---|---|
| `asan` | errores de memoria y comportamiento indefinido (ASan + UBSan) |
| `tsan` | choques entre hilos |
| `memcheck` | memoria sin inicializar, que ASan no ve, y fugas (valgrind). Helgrind no: hace lo mismo que `tsan`, más lento |
| `tidy` | clang-tidy, con lo apagado explicado en `nucleo/.clang-tidy` |
| `cppcheck` | cppcheck |
| `complejidad` | funciones con más de 15 caminos, también en la interfaz, salvo las de `nucleo/cmake/complejas.txt`. Necesita uv o pipx |
| `difuso` | fuzzing con libFuzzer: datos rotos al azar al motor, un minuto por programa (`-DHORYZON_DIFUSO_SEGUNDOS=`). Necesita clang y `libclang-rt-dev`, y no va en `calidad` |

`OBRA=obra/asan bash pruebas/todas.sh` (u `obra/tsan`) usa esos motores en el escritorio de prueba. Con ASan los escenarios también buscan fugas. Se compila con GCC 15, CMake 3.29 o más y Ninja; clang solo hace falta para `tidy` y `difuso`.

Fuzzing hay en dos niveles:

- **El motor** (`nucleo/pruebas/difuso.cpp`): pedidos, avisos de niri y de Hyprland, cada archivo guardado y la calculadora. Parte de ejemplos reales (`nucleo/pruebas/semillas`) y les cambia el sentido sin romperles la forma. Adentro, cerrar y abrir programas está anulado. `repaso-*`, en `ctest`, repite esos ejemplos con 150 cambios fijos cada uno, sin necesitar clang, y por eso también pasa por ASan, TSan y valgrind. Lo que rompa algo se guarda como ejemplo nuevo.
- **La interfaz** (`pruebas/guiones/azar.sh`): clics, teclas, arrastres y paneles al azar. `SEMILLA=7 SEGUNDOS=60` cambia qué y cuánto. Corre encerrado con bwrap: ve la PC en solo lectura, sin red y sin llegar a ningún programa de verdad.

## Errores

Todo lo que falla queda en el registro del sistema, con fecha y hora, también de sesiones anteriores:

```sh
journalctl --user -t horyzon
```

Ahí van la interfaz, el motor, el que dibuja el fondo y cada vez que algo se cae y se levanta, con el panel que estaba abierto. Sin systemd, va a `~/.local/state/horyzon/registro`. Hasta enero de 2027 se perdía: niri manda a `/dev/null` la salida de lo que abre.

## Chaos testing

`pruebas/guiones/caos.sh` usa el escritorio al azar y a la vez rompe cosas: cierra o congela el motor y la interfaz, llena el disco, arruina o borra los ajustes, borra el socket y las copias, manda pedidos rotos, 60 conexiones a medias, 25 avisos juntos, cambia la resolución, y varias de esas juntas. Mientras dura puede fallar todo menos las ventanas y la sesión; al parar, tiene que volver solo: barra, paneles, ajustes que se guardan, avisos, y sin gastar de más. Al final bloquea la pantalla y tira todo: tiene que seguir bloqueada. `SEMILLA=7 SEGUNDOS=60` cambia qué y cuánto; la semilla repite las elecciones, pero no los tiempos exactos. Lo que encontró: que si se congelaban los dos no quedaba nadie mirando, y que Quickshell se reiniciaba por su cuenta tras un error de memoria y las caídas no se contaban.

## Si algo falla

Son cuatro programas separados: el motor de ventanas (niri), el motor de Horyzon, la interfaz y el que dibuja el fondo. `romper`, `culpable`, `solo` y `partes` rompen cada cosa a propósito y miran que el resto siga. No hay un "modo seguro": todo esto está siempre prendido y se deshace solo.

| Qué falla | Qué pasa |
|---|---|
| El motor se cae o se congela | La interfaz lo levanta: en 1,5 s si se cayó, en 30 s si se congeló |
| La interfaz se cae o se congela | `iniciar` la levanta: enseguida si se cayó, en 30 s si se congeló (la cierra el motor). Las ventanas siguen |
| Se congelan los dos a la vez | Lo nota `iniciar` en un minuto y medio como mucho: mientras ambos responden, el motor toca su socket y `iniciar` le mira la hora |
| La interfaz se cae dos veces con el mismo panel abierto | Ese panel queda cerrado hasta la próxima sesión, con un botón para probarlo; lo demás sigue entero |
| La interfaz se cae tres veces seguidas sin un culpable claro | Deja lo básico (ventanas, dock, buscador, sesión, permisos y bloqueo) y a los 5 minutos prueba todo de nuevo, solo. Si se cae otra vez, espera el doble |
| Un panel o una pieza no abre | Falta esa parte y avisa; lo demás anda. Si es el bloqueo, no finge que bloqueó |
| El fondo no se puede dibujar | Queda una foto |
| niri se cae | **Se cierra la sesión con todo lo abierto.** En Wayland las ventanas viven en él. KDE está mejor en esto: el suyo se levanta solo y parte de los programas sobrevive. La próxima vez arranca el niri del sistema si el propio no llegó a mostrar la barra |

## CI

En cada cambio, GitHub Actions corre en un contenedor `ubuntu:26.04` las pruebas del motor, los controles de arriba y los escenarios en un sway invisible, con el niri de `motor/`. Los de Hyprland (`hypr`, `hyprvista`, `avisabloqueohypr`) corren con Hyprland manejando una pantalla virtual (vkms). Los de Brave (`brave`, `braveespiral`, `bravegpu`, `juegocierra`, `dialogo`, `congelar*`), `recorte` y `bloqueotrabado` no corren ahí porque los runners no tienen placa de video (el detalle está en `.github/workflows/ci.yml`). Lo mismo en tu PC:

```sh
./construir.sh && ./construir-motor.sh
cmake --build .trabajo/obra --target calidad
bash pruebas/todas.sh
```

`todas.sh` sale con error si algún guion escribe `MAL`, no termina o deja caído el escritorio. En una máquina lenta, `HORYZON_LENTO=2 HORYZON_TOPE=240 HORYZON_PARALELO=1` estira las esperas y corre de a uno.

## Seguridad

- El motor escucha en un socket Unix de `$XDG_RUNTIME_DIR` (carpeta 0700, socket 0600) y rechaza a quien no sea tu usuario. Sin esa carpeta no arranca: no usa `/tmp`. Nada escucha en la red.
- Un programa que ya corre con tu usuario sí puede darle órdenes, igual que a niri o a Hyprland. Puede bloquear la pantalla, no desbloquearla.
- La contraseña va directo a PAM (bloqueo) o a polkit (permisos) y se vacía al enviarla; no se guarda ni se anota. Qt no permite borrar con seguridad esa memoria.
- Lo copiado queda solo en memoria, sin lo que un gestor de contraseñas marca como secreto.
- Las órdenes con datos los pasan como argumentos, nunca pegados al texto del shell. `basura` le manda 1500 pedidos rotos al socket.

## Aprendido

- `apt-get download` cortado deja el archivo incompleto con su nombre final: se baja aparte y se mueve entero.
- `git pull` desde una copia recortada (la de la CI) se rechaza sin `--update-shallow`.
- `iniciar` no puede tomar "no contestó a tiempo" por "terminó la sesión": con la PC cargada y la pantalla bloqueada se iba, y no quedaba dónde poner la contraseña.
- El motor y la interfaz se vigilan con un "vivo" cada 5 s. Se cuentan avisos sin respuesta y no la hora, porque al volver de suspender la hora salta y parecería congelado. El motor solo cierra a la interfaz si sigue siendo su padre: si ya murió, el padre pasa a ser systemd.
- Un valor de otro tipo en `ajustes.json` tiraba al motor en cada arranque; ahora se saltea ese valor. Lo encontró el fuzzing, igual que dos órdenes que en Hyprland se cortaban a la mitad.
- `Qt.createComponent` necesita un padre: sin él, el recolector se lo puede llevar. Con una parte escrita directo en `shell.qml`, un solo archivo que no carga dejaba el escritorio entero sin interfaz.
- En un sandbox de solo lectura el bus no anda si no puede escribir en `/sys/kernel/security/apparmor`.
- Batería (`Bateria.qml`): se ve solo si UPower dice que es una notebook. Avisa una vez al bajar de 20, 10 y 5 %, y vuelve a avisar recién después de enchufarla. Probada con un UPower de mentira (`bateria.sh`); falta una notebook de verdad.
- Editar el escritorio: cada cosa es una pieza de `Catalogo.qml` (un archivo por categoría en `servicios/catalogo/`) y `Diseno.qml` guarda dónde está (`barra` y `sueltas` en los ajustes). Lo que se anota adentro y las opciones del clic derecho (color, recuadro y las suyas, que se declaran en el catálogo) van en `piezas`, por `Piezas.qml`. Los paneles se arman con las mismas piezas, por eso se les puede sacar una parte. Un panel se abre al lado de su ícono, esté donde esté.
- Sin placa de video, abrir la captura cerraba la interfaz: Quickshell 0.3.2 pide `get_default_feedback` de linux-dmabuf sin mirar la versión, y sin placa niri ofrece la 3, que no lo tiene. Lo encontró `azar` en la CI. Ahora `iniciar` se da cuenta y la captura avisa en vez de abrir.
- La captura es propia y no la de niri: la de niri no deja mover el recuadro desde las puntas. La pantalla se congela con `ScreencopyView` y se recorta con `ShaderEffectSource.sourceRect`, que da el tamaño exacto.
- En QML: una fila o columna escondida mide 0, así que de su tamaño no puede depender si se muestra; y no se acomoda hasta dibujarse, así que antes de mostrar una ventana chica va `forceLayout()`. Un `id` igual a una propiedad (`mesa: mesa`) se apunta a sí mismo adentro de un componente. `Canvas` no siempre carga una imagen: el color se lee de un PPM.
- La lista de atajos se lee de `niri/horyzon.kdl`: `// == Nombre` abre un grupo, y el nombre es el `hotkey-overlay-title` o el comentario del final.
- Un escritorio guardado (`nucleo/src/mudanza.cpp`) se filtra con una sola tabla, al guardarlo y al traerlo: lo que no está en la tabla no pasa. Un ajuste nuevo que se quiera llevar se suma ahí, y si puede ejecutar algo, aflojar el bloqueo o mandar datos afuera, no se suma. Las opciones de las piezas salen del catálogo; lo demás que guarda una pieza cuenta como escrito por la persona.
- Fondo: es un cálculo, no una foto ni una imagen de IA; lo único que no se calcula son las estrellas y el mapa de la luna. El lugar y el clima salen de un número al azar, uno nuevo cada 3 horas (se cambia en Ajustes) y en cada sesión; el sol, la luna con su fase y las estrellas, de la hora y la ciudad de la zona horaria, sin internet. La luna se agranda unas 6 veces y el sol 2: a tamaño real casi no se ven.
- Lugares del fondo: mar, islas, lago, costa, sierras, pradera, dunas, mesas, volcán, bañado, fiordo y acantilado. Climas: templado, boreal, otoñal, nevado, seco, tropical y árido. Cada lugar sale solo con los climas que le van.
- Árboles del fondo: eran un cono y un huevo, con las copas cortadas al salirse de su casilla, y parecían rombos y hongos. Ahora cada especie se arma hoja por hoja una vez, desde cuatro alturas, y el rayo lee esa imagen.
- Pasto del fondo: hojas de verdad, unas 380.000 por vuelta, más juntas cerca y nunca más finas que un punto. A unos 2 km ya se fundió con el color del suelo.
- Sombras del fondo: la de los cerros y la de las nubes se calculan una vez para todo el mapa; antes, en cada punto de cada vuelta. Con eso se pagó lo nuevo. Cerca del que mira se saca la de las nubes: el cielo se abre alrededor del sol, y el pasto quedaba negro con el sol a la vista.
- `horyzon-fondo` con `tiempos=1` dice en qué se va el tiempo. `HORYZON_FONDO_CADA`, en milisegundos, es solo para las pruebas.
- El fondo lo dibuja otro programa (`horyzon-fondo`) y no la barra: si la placa se queja, no se cae nada. Va en franjas de pocos milisegundos con descansos y prioridad baja, y elige la placa que no está mostrando la pantalla. Nunca dibuja con algo en pantalla completa. Guarda la última imagen en la carpeta de la sesión: por eso reiniciar la barra no cambia el lugar.
- Dibujar al entrar no sirve: una PC de 2016 necesita de 20 a 45 segundos. Por eso queda hecho de antes un fondo para cada uno de los seis momentos del día (`~/.cache/horyzon/fondos`, menos de 1 MB cada uno): al entrar se pone el que toca y después se repone, de a uno cada 30 segundos. El cielo es el de algún rato de ese momento, no el del minuto exacto. Solo la primera vez, sin ninguno hecho, aparece una de las seis fotos; ponerla siempre y fundir la otra encima demoraba medio segundo más.
- La bandada se arma en tres dimensiones, acostada en el aire, y se proyecta como todo lo demás: dibujada directo en la pantalla, la V quedaba parada y cada pájaro apuntaba para cualquier lado. Cruza de lado porque en diagonal la V se ve como una L.
- De noche la luz es tan poca que los decimales cortos de la placa (16 bits) dejaban manchas de colores: toda la cuenta se hace con el sol más fuerte y se compensa al final.
- Las constelaciones se marcan solo si entran enteras y sin nubes ni montañas adelante, hasta tres. Las líneas se apagan al llegar a la estrella: cortadas de golpe parecían rectángulos sueltos.
- Erosión: empieza en un mapa de 64 o 128 puntos y afina de a doble, que es como salen los valles grandes sin esperar miles de vueltas. Con `cava` alto o `levanta` bajo se ven más surcos pero las montañas quedan petisas; se eligió lo que conserva las cumbres. Se usa la diferencia con el relieve original, así el detalle fino no se pierde.
- Los bosques eran una mancha de ruido: de cerca parecían musgo. Ahora hay un árbol por casilla de 9 metros como mucho (pinos y copas redondas, con tronco y sombra), hasta 8 km (`arboles=`, 0 los saca); más lejos queda la mancha, que a esa distancia se ve igual.
- Lo lento era la erosión y las nubes. Erosión: la cola de prioridad pasó a estantes por altura y una sola pasada ordenada; el resultado salió idéntico punto por punto en 4 mapas, de 2,3 a 1 segundo, y mientras tanto la placa compila. Nubes: el ruido lejano se lee de una versión más chica (mipmaps), donde no hay nube se avanza el doble y se corta cuando ya no pasa luz; contra una imagen de 300 muestras, la diferencia nueva es 0,03 de 255 niveles y el grano que ya había, 3,8.
- Boost, medido: su cola (`d_ary_heap`) en la erosión tarda entre 2 % menos y 9 % más que los estantes, y la de C++, de 7 a 28 % más; un servidor de líneas con Asio compila en 5,2 s contra 1,3 y pesa 154 KB contra 19. Nada de eso paga 185 MB de encabezados para quien compila. Convendría si hiciera falta red, otro sistema operativo o muchas tareas a la vez.
- El rayo que busca montañas frena a la altura del pico más alto de ese mapa. Antes era un número fijo (3,2 km) y los lagos llegan a 4,5: los picos salían cortados.
- Dos manchas viejas que aparecieron mirando muchas imágenes: una raya amarilla en las sierras (la cámara quedaba apenas arriba de la base de las nubes: ahora la base va siempre por encima) y puntos rojos en el agua al anochecer (al rayo del reflejo se le acababan los pasos rozando un cerro y se tomaba como cielo: si termina pegado al suelo, es suelo).
- El resplandor leía un `std::vector` ya movido de lugar y casi no se veía; arreglado, quemaba el sol, y por eso cada tamaño suma solo un cuarto. Los punteros a elementos de un `vector` no sobreviven a `push_back` ni a `reserve`.
- Con el sol bajo el horizonte, las nubes altas que dispersan mucho hacia adelante arman una mancha que parece otro sol: ahí se reparte más la luz. Alrededor del sol y la luna las nubes se abren un poco.
- La niebla cercana toma la luz de todo el cielo, no solo la del horizonte que tiene atrás: si no, al anochecer el suelo parecía prendido fuego.
- Al acomodar se enfoca un instante la primera ventana para que la vista arranque ahí. niri pone lo que se abre al lado de la que tiene el foco: si se abre otra en ese momento, queda corrida. Por eso al final se vuelve a preguntar y se la lleva después de la que estabas usando. Qué ventana estás usando se le pregunta al motor, no al último aviso.
- La CI falló dos veces por módulos de Qt que en Ubuntu son paquetes aparte (`QtCore` en `Captura`, `QtQuick.Shapes` en `PanelTiempo`): sin ellos la interfaz no arranca. `preparar.sh` ahora lo revisa antes de correr nada; quien instale Horyzon necesita `qml6-module-qtquick-shapes`.
- En las pruebas, si se desconecta el mouse de mentira niri suelta las teclas apretadas: queda uno conectado siempre.
- Acercarse (`motor/niri/src/desktop_zoom.rs`) agranda la imagen ya armada, como Hyprland y KDE. El mouse sigue en coordenadas del escritorio, así los clics, arrastres y menús no se enteran. Las letras se ven algo borrosas de cerca: el programa dibuja al tamaño chico. Ideas de driftwm (la pantalla es una cámara) y Phantomat.
- Ese atajo no es una acción de la configuración a propósito: con una acción que no conoce, el niri del sistema rechazaría todo el archivo y arrancaría sin nada de Horyzon.
- Las ventanas se acomodan en cuadros parejos. La espiral de Hyprland es solo una opción del panel de acomodar: se pidió el acomodado de Hyprland sin ella. Dónde va cada una lo decide `nucleo/src/reparto/` y la pone niri (`motor/niri/src/layout/dwindle/`), no el motor con columnas: Modrinth no acepta menos de 1100 de ancho, y con columnas de 942 empujaba a las demás afuera de la pantalla. Ahora a esa se le da el tamaño que pide y se dibuja achicada en su lugar. Al arrastrar una, cae en el cuadro que va a tener cuando la sueltes: contando solo las que quedaban, con dos ventanas no se podía pasar a la izquierda.
- Un grupo sin bordes (`motor/niri/src/layout/canvas.rs`) es la capa flotante de niri vista por una cámara. Lo que ya flotaba (el video del navegador, el cajón) se queda en la pantalla. De lejos las ventanas se agarran pero no se usan: el programa no sabe que se lo ve chico.
- niri contesta una orden por cuadro. Mover una isla de ocho ventanas con ocho órdenes tardaba un cuarto de segundo por paso y la estiraba; ahora es una sola orden, y de varios pasos juntos se hace el último.
- La espiral (`motor/niri/src/layout/dwindle/`) es una columna de niri con otra forma de repartir el espacio, así sigue andando todo lo demás. Cada ventana nueva se queda con la mitad de la que estabas usando, sin límite. A ninguna se le pide menos de 640×360: más chica se dibuja achicada, y por eso al acercarse aparece entera y se lee. De cerca se le pide que dibuje a más resolución; las de X11 (Brave, por ejemplo) no saben y se achicaban adentro de su lugar, así que a esas se les da de verdad el tamaño con que se las ve.
- El motor no mueve el foco para armar la espiral: en una PC lenta se lo sacaba a la ventana recién abierta y la siguiente partía otra. Lo encontró la CI; la prueba abre una después de cada orden.
- Hyprland vuelve a elegir "al lado" o "abajo" cada vez que cambia un tamaño y las ventanas saltan. Acá se elige al abrir o cerrar, y con margen.
- El doble clic de la rueda obliga a esperar un cuarto de segundo antes de darle el primer clic a la ventana: si no, pegaba texto o cerraba una pestaña. Solo donde acercarse serviría de algo.
- Esas órdenes las pide el motor por el socket y no están en `niri/horyzon.kdl`: el niri del sistema rechazaría todo el archivo. Si contesta que no las conoce, el motor acomoda en cuadros.
- Las ventanas se achican para entrar todas (`Grupos::revisar`). Los avisos de niri llegan de a uno y con el motor ocupado quedan viejos: antes de acomodar se le pregunta cómo está todo, y si mientras tanto se abrió otra ventana no se le saca el foco.
- En otro escritorio, los programas Wayland ya dejaban de dibujar; los X11 no (Brave seguía a 57 cuadros por segundo). `motor/xwayland-satellite/` les avisa que están escondidos: de 29 % de un núcleo a 0 %, y el sonido sigue. A los que están en pantalla completa no, porque algunos juegos no vuelven bien.
- Con clang instalado en el sistema, compilar niri fallaba: sus encabezados y los de `.trabajo/rust` se tapaban entre sí.
- `rc::check` solo avisa por pantalla: va siempre adentro de un `CHECK`. Había tres sueltos, que podían fallar sin que nadie se enterara.

- `QEasingCurve` (Qt 6.10) se cae con más de 10 tramos Bézier. Hay una prueba que lo vigila.
- El JavaScript de Qt no anda bien con `a?.(b)` ni tiene `Object.fromEntries` ni `flatMap`.
- Un `Region` que se achica y vuelve a crecer puede quedar chico: por eso el borde que llama al dock es otra ventana.
- La regla `blur true` de niri desenfoca la superficie entera; la zona la tiene que pedir la interfaz.
- El cajón de ventanas escondidas era un espacio fijo de niri, el primero: en la vista parecía un escritorio vacío que te echaba al entrar. Ahora nace al guardar algo, va último, se saltea con la rueda y los atajos, y se va al vaciarse. Si se lo elige en la vista, pasa a ser un escritorio común.
- Chromium (Brave, Discord) pide mover su ventana con "botón 0" y xwayland-satellite lo descartaba: la barra no arrastraba. Tampoco pasaba agrandar ni minimizar. Se arregla en `motor/xwayland-satellite/`.
- Un programa X11 que nace pidiendo pantalla completa (muchos juegos) quedaba en ventana, con la barra y el dock a la vista: lo dice en `_NET_WM_STATE` antes de aparecer, y xwayland-satellite solo miraba si medía justo lo que el monitor. También en el parche.
- La PC no se duerme sin bloquear. El botón de encendido, la tapa y `systemctl suspend` no pasan por el menú: se le pide a logind un freno de suspender ("delay") y se suelta cuando la pantalla ya está tapada. logind espera como mucho 5 s.
- El motor saltea los pedidos con más de 64 niveles: un JSON con miles agota la pila y lo cerraba.
- Lo que viene de afuera (avisos, títulos, nombres de archivos) va como texto común. Qt, si el texto "parece" HTML, baja las imágenes que nombra: avisaría a otro que se leyó.
- Los avisos sobreviven a una caída de la interfaz: se guardan hasta 50 en `$XDG_RUNTIME_DIR`, que es memoria y no disco, y solo los lee el usuario. Vuelven sin botones, porque el programa ya no los espera; los pasajeros no se guardan, y "Vaciar" los borra también de ahí.
- `ManagedOOMPreference=avoid` con `systemctl set-property` se anota pero no se aplica hasta que cambia otra propiedad del grupo (systemd 259): se ve con `getfattr`, no con `systemctl show`. Por eso va junto con `MemoryLow=0`.
- niri rechaza toda la configuración por un solo error, y abre con la suya de fábrica. Como `pc.kdl` lo escribe cada persona, `niri/configuracion` lo mira antes de abrir y, si está mal, sigue con el último que anduvo.
- Lo guardado que existe y no se puede leer no se pisa. Siempre se lee con `leerArchivo`: los iteradores de C++ tiran una excepción si el disco falla o si es una carpeta. Lo prueba `rotos`.
- Hacen falta niri 26.12 y Quickshell 0.3.0, o más nuevos. `revisar.sh` lo mira antes de compilar y corta: con un aviso solo, quedaría instalado algo que no anda bien. La versión que ya estaba sigue.
- En Quickshell 0.3.2, un `IdleMonitor` al que se le cambia el tiempo no avisa nunca más: hay que crear uno nuevo.
- La interfaz no se recarga sola: los cambios entran cuando `iniciar` la lanza de nuevo. Lo piden `iniciar` y `shell.qml`, y van los dos. Las pruebas del bloqueo miran la pantalla, no solo la marca.
- En niri, arrastrar una ventana de costado por su barra desliza el escritorio entero y esconde las demás. No hay opción para apagarlo: `motor/niri/`.
- Mientras un programa tiene abierto un cuadro de abrir o guardar, no recibe ni un clic. Ese cuadro lo abre Archivos en su nombre y, si el programa es X11, sin decir de quién es: quedaba como una ventana suelta al costado y Brave parecía muerto. niri no escuchaba la señal estándar de "soy un cuadro que bloquea" (`xdg_dialog_v1`): ahora sí (`motor/niri/`), y una regla en `niri/horyzon.kdl` cubre los pedidos del navegador con el niri del sistema. Además el cuadro va siempre con quien lo pidió: si lo llevás a otro grupo lo sigue, y tocar el programa te lleva al cuadro (`Cuadros` en `acompanar.cpp`). Lo prueba `dialogo` con el Archivos y el Brave de verdad.
- Brave va por X11 a propósito: en modo nativo hay un cuelgue de niri conocido con esta placa y driver.
- Con NVIDIA dibujando, los programas hechos con Chromium parpadean o muestran pedazos viejos si niri no espera a que el cuadro esté terminado ([niri 2477](https://github.com/niri-wm/niri/issues/2477), [3777](https://github.com/niri-wm/niri/discussions/3777)). Se arregla con `wait-for-frame-completion-before-queueing` en `pc.kdl`, y `instalar.sh` lo pone solo. En la pantalla invisible no se puede reproducir: esa parte solo existe en la real.
- La pantalla se configura por nombre de monitor y no por conector: al pasar el cable de la GTX a la placa madre se perdieron los 75 Hz sin ningún aviso.
- Otros programas saben si está bloqueada por `LockedHint` de logind: niri lo avisa solo; en Hyprland, la interfaz. `loginctl lock-session` bloquea; `unlock-session` no abre, porque lo puede pedir cualquier programa.
- Hyprland rechaza un bloqueo que no pudo dibujar en 5 s y deja un cartel sin dónde poner la contraseña: se insiste hasta que entre.
- `HORYZON_BLOQUEADO` lo pone `iniciar` y vale solo para ese arranque.
- Sin explicar: el 1-1-2027, al cerrar Roblox, Brave quedó vacío unos 30 s (se veía el fondo y una franja negra) y volvió solo. En 20 milésimas dejó de estar escondido y recibió tres tamaños; el último cuadro era el del primero. Con el mismo niri y las mismas ventanas salió bien 20 de 20 veces. La PC tenía 3 GB en el disco por falta de memoria, y eso no se pudo imitar. El niri con los cuadros propios le manda menos tamaños: se ve en 0,23 s, antes 0,62. Si vuelve, mirar `journalctl --user` por `configuring toplevel`. Lo vigila `juegocierra`.
- La prueba `brave` usa `--disable-gpu`, así que no ve fallas de la placa: para eso está `bravegpu`. F11 mandado con `wtype` no le llega bien a un programa X11; la pantalla completa se prueba con un clic.
- Cada ícono de la barra abre lo suyo y nunca un panel general (`iconos` lo prueba uno por uno).
- Un micrófono sin nada enchufado aparece igual en la lista, pero WirePlumber no lo usa aunque lo elijas: parecía que el clic no andaba. El panel ahora dice "Nada enchufado", y nombra las salidas por lo que son (el monitor por su modelo) y no por el chip.
- `main` ignora SIGCHLD para no juntar hijos muertos; con eso `std::system` y `waitpid` siempre dicen que falló. Quien necesite el resultado tiene que volver a SIG_DFL antes (`correr` en `herramientas.cpp`).
- `wl_display_disconnect` no libera los objetos creados: antes va `liberar(...)` (`liberar.hpp`).
- Hilos: `Archivos` usa `jthread` porque se puede cortar a la mitad. `Retratista` usa `thread` porque no: termina solo en 400 ms y hay que esperarlo antes de borrar sus archivos. Todo lo demás es un solo bucle con `poll()`.
- Una tecla simulada se pierde si el teclado falso recién se conecta y la PC está ocupada: `wtype -s 80` antes.
- Nadie lee `Pipewire.default…` directo: todo pasa por `Sonido`. Quickshell 0.3.2 borra el aparato que se va y por un instante lo sigue dando como elegido; leerlo ahí tiraba la barra al desenchufar algo o reiniciar el sonido. Lo repite `sincaida`.
- Al ordenar por tipo, los eventos de niri llegan después de mandar todo: el escritorio vacío donde va cada grupo se pregunta en el momento (`Grupos::vacio`).
- Un panel con teclado le saca el foco a la ventana: la barra recuerda la última usada en `Motor.actual`.
- Un panel abierto tapa toda la pantalla para cerrarse al tocar afuera. La barra queda fuera de esa tapa (`mask`): si no, el primer clic en otro ícono solo cerraba. El pedido de contraseña sí tapa todo.
- El menú del fondo va en una capa de arriba: un `PopupWindow` del fondo quedaría debajo de las ventanas.
- El reloj del fondo es una ventana chica aparte; con las rayas adentro del fondo se redibujaba la pantalla entera.
- El foco cambia con clic. Que siga al mouse, como en Hyprland, confunde cuando hay ventanas encimadas.
- El primer movimiento de un mouse virtual recién conectado a sway se pierde, y `wtype` por afuera no manda Windows: las dos cosas daban fallas falsas. Ver `pruebas/comun.sh`.
- Las pruebas con órdenes (`niri msg`) daban bien y en la sesión real no se podía arrastrar nada: `vista`, `guardar` y `brave` usan mouse y teclado, y un Brave de verdad.
- Un programa lanzado con `&` desde un script ignora Ctrl+C (INT), y lo heredan sus hijos: el grabador no cerraba el archivo. Se arregla con `env --default-signal=INT`.
- Para grabar en esta PC solo sirven `h264_nvenc` y `libx264`; por VAAPI la AMD se cuelga y la Nvidia falla. `grabar.sh` prueba en orden y descarta lo que no arranca en 3 segundos.
- Hyprland 0.53 no entra solo en sway: pide una versión más nueva de un protocolo y se queda esperando antes del primer dibujo. Las pruebas le cargan `nucleo/pruebas/hyprland_en_sway.cpp`, que arregla las dos cosas; adentro de niri no llegaba a dibujar. Con NVIDIA no consigue memoria de video: usa otra placa, y si no hay se saltea avisando. Con una ruta larga no crea su canal de avisos.
- En Hyprland los cuadros los arma el motor (`nucleo/src/ventanas/hyprland*.cpp`): su acomodado parte siempre en dos, así que se sueltan las ventanas y vuelven a entrar de a una diciendo dónde, todo en una sola tanda que no se llega a ver. Mientras arrastrás una o hay un panel abierto, espera: cambiar el foco ahí cortaba el arrastre.
- Las vistas previas y la captura de una ventana sola anduvieron en Hyprland con su protocolo (`hyprland-toplevel-export`) y quedaron afuera: eran 140 líneas para una sola base y el límite es de unas 100. El parche está guardado en `.trabajo/guardado/hyprland-con-vistas-previas.patch`, fuera del repo.
- La configuración de `hyprland/` sirve hasta Hyprland 0.56: la 0.57 solo lee Lua y cambia la forma de las órdenes.
- Una superficie que cambia de ancho antes de su primer dibujo a veces queda estirada: el dock ocupa siempre todo el ancho y deja pasar los clics con `mask`.
- Qt no dice si Bloq Mayús está puesto: se deduce de la letra que llega y de Shift.
- Al pasar de la vista al buscador se perdían letras: la vista se queda con el teclado hasta que el buscador lo tenga.
- Las miniaturas en niri salen por `ext-image-copy-capture`; Quickshell solo sabe pedirlas a Hyprland. Van en otro hilo: tardan 60 a 85 ms cada cinco ventanas y frenaban los atajos.
- La rueda puede llegar partida en varios eventos: `Muesca.qml` los junta.
- zbar adivina el idioma de un QR y rompe la ñ: se le piden los bytes tal cual.
- Todos los guiones van en `bwrap` y no ven los procesos de verdad; si alguno los ve, `probar.sh` no sigue. Antes lo pedía cada guion con una palabra en un comentario: un cambio dejó de leerla y el 1-1-2027 `cerrar.sh` cerró programas reales. El sonido se prueba con un PipeWire propio y un parlante que no existe.
- La luz nocturna no se puede probar en una pantalla invisible: el control de color solo existe en la real.

## Consumo (medido en la pantalla invisible, 10 s; mínimo que se distingue: 10 ms)

| | Motor | Interfaz | niri |
|---|---|---|---|
| Quieto | 0 ms | 10 ms | 10 ms |
| Panel abierto | 0 ms | 10 ms | 0 ms |
| Con música y rayas | 50 ms | 310 ms | 330 ms |
| Con música y el reloj a la vista (8 s) | 30 ms | 400 ms | 440 ms |
| Juego en pantalla completa | 0 ms | 0 ms | 10 ms |
| Memoria | 18 MB | 162 MB | 129 MB |

`gasto` mide esto en cada cambio y da rojo si algo se pasa: cuántas veces por segundo despiertan al procesador la interfaz y el motor (quietos, unas 15; con el catálogo abierto, 60), la memoria, el tiempo hasta ver la barra y cada pieza del catálogo. Una sola animación que no para pasa de 1000. Los topes están en `pruebas/gasto.py`; si algo los pasa a propósito, se suben ahí y se dice por qué.

Un solo hilo dibuja todas las ventanas de la interfaz (`QSG_RENDER_LOOP=basic`, en `iniciar`), salvo que no haya placa de video. De fábrica Qt abre uno por ventana, y cada pieza suelta es una. Medido el 2-1-2027, antes y después:

| | Un hilo por ventana | Uno solo |
| --- | --- | --- |
| Memoria, sin piezas y con nueve | 213 y 311 MB | 192 y 235 MB |
| Memoria con 111 piezas, sin placa de video | 709 MB | 423 MB |
| Abrir el panel: un cuadro cada | 31 ms (1 % peor: 83) | 19 ms (57) |
| Dos pantallas, de 60 y 24 cuadros | las dos a 24 | cada una a la suya |
| Procesador con varias cosas moviéndose | 4,9 s | 6 s |
| Sin placa de video (queda como de fábrica): abrir el panel, un cuadro cada | 57 ms, 2,7 s de procesador | 78 ms, 1,4 s |

Al entrar, el fondo ya hecho se ve medio segundo después de arrancar la interfaz; con dos núcleos al 55 %, como una notebook de 2016, un segundo. Dibujar el de repuesto, sin descansos y a 1080p, tarda de 1,1 a 1,6 segundos en una GTX 1070 (antes, de 2,7 a 3) y de 1,3 a 2,7 en la placa integrada de una Ryzen 5700G (antes, de 4,4 a 7,6), con otro trabajo usando 5 núcleos; con los descansos de siempre, de 2,4 a 4,2. Gasta alrededor de 1 segundo de un núcleo (antes 2,5), una vez cada 3 horas. Imitando una PC de 2016 tardaba de 20 a 45 segundos; no se volvió a medir.

Las rayas gastan 0,4 % del procesador entero, solo mientras suena algo; jugando o con la pantalla bloqueada se apagan. Se pueden sacar en Ajustes.

Lo que se hizo más liviano el 1-1-2027, comparando las dos interfaces en el mismo escritorio de pruebas y sin otro trabajo en la PC:

| | Antes | Después | Por qué |
|---|---|---|---|
| Un título que cambia 10 veces por segundo, a la vista | 6,2 % de un núcleo | 2,3 % | El dock se redibujaba entero por un rótulo escondido: en Qt, cambiar un texto que no se ve también dibuja |
| Lo mismo, en otro espacio | 2,5 % | 0,8 % | Lo mismo |
| Abrir Ajustes, desde la segunda vez | 600 ms de procesador | 85 ms | Achicaba fotos 4K cada vez; las muestras ya vistas quedan en memoria (88 KB cada una). La primera vez sigue en 520 |
| Buscador, por letra | 6,2 a 6,9 ms | 4,6 a 5 ms | Reusa las filas en vez de hacerlas de nuevo |

Ya estaba bien y no se tocó: la barra y el dock aparecen a los 0,23 s, los paneles entre 4 y 25 ms, el motor tarda unos 4 ms por letra con los archivos incluidos, y le manda a niri 2 pedidos por cada ventana que se abre (las listas de ventanas y de espacios) y ninguno quieto. Cargar los paneles después de la barra la adelanta 52 ms una sola vez al entrar, con el mismo gasto: no vale tocar `shell.qml`, que carga el bloqueo.

Se midió con `HORYZON_INTERFAZ` apuntando a una copia de la interfaz vieja. Procesador: `/proc/<pid>/stat`, que da saltos de 10 ms. "A la vista" es cuando niri muestra la capa; no cuenta el primer dibujo.

## Falta

Lo pendiente está en los [issues](https://github.com/B1T64/horyzon-desktop/issues).

- No se agregó, a propósito: GSConnect (necesita emparejar un celular), íconos en el escritorio y selector de emojis (ensucian), traductor (manda lo que leés afuera), congelar juegos (los de internet te echan), agrandar el puntero al sacudir el mouse (niri no avisa dónde está), aviso de actualizaciones.
