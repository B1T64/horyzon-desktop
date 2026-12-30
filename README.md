# tero

Escritorio para Linux: cómodo con mouse, ordenado y que no molesta mientras jugás. Usa [niri](https://github.com/YaLTeR/niri) para las ventanas y [Quickshell](https://quickshell.org) para dibujar.
Nombre provisorio.

![tero](vista%20previa.png)

## Partes

- `nucleo/`: motor en **C++23**. Escucha a niri, busca, calcula, guarda lo copiado y maneja el cajón. Duerme hasta que pasa algo.
- `interfaz/`: barra, dock, buscador, avisos y copiado en **QML**. Solo dibuja; se eligió porque lo dibuja la placa de video y porque es lo que usan Dux y Caelestia.
- `niri/tero.kdl`: configuración de niri. `datos/ajustes.json`: colores, programas fijados, cajones y juegos.
- `COPIADO.md`: qué salió de dónde. `referencias/`: código que no se pudo juntar.

## Uso

| Mouse | Teclado | Hace |
|---|---|---|
| Lupa | Súper+Espacio | Abrir, calcular, convertir |
| Íconos de Discord, Spotify y Terminal | Súper+D, M, T | Bajan y se esconden |
| | Súper+G | Guarda o devuelve la ventana actual |
| Portapapeles | Súper+C | Lo último copiado |
| Reloj | Súper+N | Avisos |
| Cuadraditos | Súper | Todas las ventanas |

`./construir.sh` compila y prueba. `bash pruebas/probar.sh pruebas/guiones/p2.sh` prueba en una pantalla invisible con programas falsos.

## Aprendido

- `QEasingCurve` (Qt 6.10) se cae con más de 10 tramos Bézier. Hay una prueba que lo vigila.
- El JavaScript de Qt no anda bien con `a?.(b)` ni tiene `Object.fromEntries`.
- Un `Region` que se achica y vuelve a crecer puede quedar chico: por eso el borde que llama al dock es otra ventana.
- La regla `blur true` de niri desenfoca la superficie entera; la zona la tiene que pedir la interfaz.
- El primer espacio de niri es el cajón, así que Súper+1 apunta al 2. En la vista general se ve como un espacio más arriba.

## Consumo (medido en la pantalla invisible)

Quieto, 10 s: motor e interfaz menos de 10 ms de procesador. Con un juego en pantalla completa, igual. Memoria: motor 19 MB, interfaz 191 MB, niri 143 MB; en total parecido a GNOME Shell (313 MB), no menos.

## Falta

- Probarlo una persona, en la sesión real, con juegos, sonido, bandeja y dos monitores.
- Bloqueo de pantalla y clave de administrador (hoy no hay ventana para pedirla).
- Ventana de ajustes. Texto desde capturas (falta el paquete de idioma de Tesseract). Imágenes en el copiado.
- Adaptador para Hyprland. Rutas fijas a `/home/b1t64` en `niri/tero.kdl`, a quitar antes de publicar.
