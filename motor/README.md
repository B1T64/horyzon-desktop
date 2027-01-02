# El motor de ventanas

Acá vive el código de otros dos programas que Horyzon usa y modifica. No los escribimos nosotros: son de sus autores, con su licencia, y cada archivo queda con los avisos que traía.

| Carpeta | Qué es | De quién | Licencia | Salió de |
|---|---|---|---|---|
| `niri/` | Ordena y dibuja las ventanas | Ivan Molodetskikh y quienes colaboran en [niri](https://github.com/niri-wm/niri) | GPL-3.0-or-later ([texto](niri/LICENSE)) | v26.12, commit `916ab0a` |
| `xwayland-satellite/` | Hace andar los programas X11 | Shawn Wallace y quienes colaboran en [xwayland-satellite](https://github.com/Supreeeme/xwayland-satellite) | MPL-2.0 ([texto](xwayland-satellite/LICENSE)) | v0.8.3, commit `b83eab9` |

El commit entero está en `origen.txt`. Se dejó afuera lo que no entra en el programa: los manuales, los resultados guardados de sus pruebas y lo que usan solo su GitHub, Nix y Fedora.

- **Qué es nuestro:** `motor/traer niri` muestra, renglón por renglón, lo que cambiamos contra el original. Los archivos que son enteros de Horyzon empiezan con su encabezado `SPDX`; los de ellos no lo llevan. El reparto de la pantalla entre las ventanas está afuera, en C++: `nucleo/src/reparto/`, que se compila junto con niri.
- **Traer una versión nueva:** `motor/traer niri v27.05` cambia la de ellos y le vuelve a poner lo nuestro. Si algo choca, dice en qué archivo. Después, `construir-motor.sh` y `pruebas/todas.sh`.
- **Fallas de seguridad conocidas:** `motor/fallas` busca las de todo lo que baja `cargo`, y GitHub lo corre los lunes. Si hay un arreglo, `cargo update -p zbus --precise 5.19.3` adentro de la carpeta cambia solo eso. Lo que se acepta va en `fallas.txt`, con el motivo.
- **Compilar:** `construir-motor.sh`, desde la carpeta de Horyzon.

Las reglas de este repo (archivos de unos 500 renglones, encabezado en cada uno, comentarios en español) valen para lo nuestro. A lo de ellos no se le cambia la forma: cada renglón tocado de más es un choque al traer la versión que sigue.
