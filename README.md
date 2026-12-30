# tero

Escritorio para Linux: cómodo con mouse, ordenado y que no molesta mientras jugás. Usa [niri](https://github.com/YaLTeR/niri) para las ventanas y [Quickshell](https://quickshell.org) para dibujar.
Nombre provisorio.

![tero](vista%20previa.png)

## Partes

- `nucleo/`: motor en **C++23**. Escucha a niri o Hyprland, busca, calcula, guarda lo copiado y maneja el cajón. Duerme hasta que pasa algo.
- `interfaz/`: barra, dock, buscador, avisos y copiado en **QML**. Solo dibuja; se eligió porque lo dibuja la placa de video y porque es lo que usan Dux y Caelestia.
- `niri/tero.kdl` y `hyprland/tero.conf`: configuración de cada motor. `datos/ajustes.json`: valores de fábrica. Lo de cada persona va en `~/.config/tero/`: `ajustes.json` (lo escribe la ventana Ajustes) y `pc.kdl` (pantalla, teclado, cursor).
- `COPIADO.md`: qué salió de dónde. `referencias/`: código que no se pudo juntar.

## Uso

| Mouse | Teclado | Hace |
|---|---|---|
| Lupa | Súper+Espacio | Abrir, calcular, convertir |
| Íconos de Discord, Spotify y Terminal | Súper+D, M, T | Bajan y se esconden |
| | Súper+G | Guarda o devuelve la ventana actual |
| Portapapeles | Súper+C | Lo último copiado |
| Reloj | Súper+N | Avisos, calendario, clima y cuenta regresiva |
| Engranaje | Súper+A | Panel de control: red, bluetooth, sonido por programa, música, USB, luz nocturna, no molestar, energía |
| Panel → Ajustes | | Fondo, colores (también sacados del fondo), efectos, dock, bloqueo, clima |
| Panel → Bloquear | Súper+L | Bloquea; solo, a los 5 minutos (jugando, no) |
| Panel → Copiar texto / color | Súper+Shift+T / C | Copia letras de cualquier parte de la pantalla, o un color |
| Panel → Grabar | Súper+Shift+R | Graba la pantalla en Videos |
| Panel → Notas | Súper+W | Bloc de notas que se guarda solo |
| Clic derecho en el dock | | Fijar, quitar, poner en el cajón, ventana nueva |
| Panel → Atajos | Súper+F1 | Lista de atajos |
| Cuadraditos | Súper | Todas las ventanas |

El buscador también encuentra archivos, proyectos de VS Code y busca en la web.

`./construir.sh` compila y prueba; `./instalar.sh` lo deja listo para tu usuario y `./instalar.sh sacar` lo quita. `bash pruebas/todas.sh` corre todo en una pantalla invisible con programas falsos (`OBRA=obra-san` busca además errores de memoria).

## Aprendido

- `QEasingCurve` (Qt 6.10) se cae con más de 10 tramos Bézier. Hay una prueba que lo vigila.
- El JavaScript de Qt no anda bien con `a?.(b)` ni tiene `Object.fromEntries` ni `flatMap`.
- Un `Region` que se achica y vuelve a crecer puede quedar chico: por eso el borde que llama al dock es otra ventana.
- La regla `blur true` de niri desenfoca la superficie entera; la zona la tiene que pedir la interfaz.
- El primer espacio de niri es el cajón, así que Súper+1 apunta al 2. En la vista general se ve como un espacio más arriba.
- Un programa lanzado con `&` desde un script ignora Ctrl+C (INT), y lo heredan sus hijos: el grabador no cerraba el archivo. Se arregla con `env --default-signal=INT`.
- Para grabar en esta PC solo sirven `h264_nvenc` y `libx264`; por VAAPI la AMD se cuelga y la Nvidia falla. `grabar.sh` prueba en orden y descarta lo que no arranca en 3 segundos.
- Hyprland 0.53 no entra en sway (pide un protocolo más nuevo) ni crea su canal de avisos si la ruta es larga. Se prueba adentro de otro niri.
- La luz nocturna no se puede probar en una pantalla invisible: el control de color solo existe en la real.

## Consumo (medido en la pantalla invisible, 10 s; mínimo que se distingue: 10 ms)

| | Motor | Interfaz | niri |
|---|---|---|---|
| Quieto | 0 ms | 0 ms | 10 ms |
| Panel abierto | 0 ms | 10 ms | 10 ms |
| Juego en pantalla completa | 0 ms | 0 ms | 10 ms |
| Memoria | 18 MB | 211 MB (antes de lo nuevo, 191) | 131 MB |

## Falta

- Probarlo una persona: sesión real, juegos, sonido, bandeja, dos monitores, wifi y bluetooth (esta PC no tiene), desbloquear y dar permisos con la contraseña de verdad, luz nocturna.
- Con Hyprland se comprobó el cajón y las ventanas, pero no cómo se ve.
- Instalar en el sistema Quickshell, wf-recorder y el español de Tesseract; hoy se usan copias en `.trabajo/`, que no van en el repo.
- No se agregó, a propósito: GSConnect (necesita emparejar un celular), íconos en el escritorio y selector de emojis (ensucian), letras de canciones y visualizador (gastan siempre), dibujar sobre capturas, aviso de actualizaciones.
