# Piezas para la barra

Una pieza es un programa aparte que le dice a Horyzon qué ícono y qué texto mostrar. Puede estar en cualquier lenguaje que escriba renglones. Si se cuelga o se cae, la barra sigue.

## La carpeta
Va en `~/.local/share/horyzon/complementos/<nombre>/`, en minúsculas y sin espacios, con el programa y un `pieza.json`:

| Dato | Qué es |
|---|---|
| `api` | `1` |
| `nombre` | hasta 40 letras |
| `icono` | el nombre de un ícono del sistema, nunca un archivo |
| `programa` | el archivo que se abre, adentro de la misma carpeta |
| `internet` | hasta cuatro direcciones `https://`, exactas. Las baja Horyzon y le pasa el texto, hasta 64 KB |
| `cadaMinutos` | cada cuánto se bajan: 30 si no se dice, 5 como poco |

Después aparece en el catálogo, en "Hechos por otros". La primera vez, y cada vez que cambia un archivo, se pregunta antes de dejarla correr.

## Lo que se dicen
Un JSON por renglón, de hasta 4 KB. La pieza contesta cada uno en menos de dos segundos.

| Horyzon | La pieza |
|---|---|
| `{"hola":1}` | `{"hola":1}` |
| `{"dato":"internet","direccion":0,"texto":"…"}` | `{"mostrar":{"icono":"…","texto":"…","color":"…","ayuda":"…"}}` |
| `{"clic":"izquierdo"}`, `medio`, `arriba` o `abajo` | `mostrar`, o `{"listo":true}` si no cambia nada |

`texto` llega a 40 letras y `ayuda`, lo que sale al dejar el mouse encima, a 200. `color` es `texto`, `tenue`, `acento`, `segundo` o `alerta`. También puede mandar `mostrar` sin que le pregunten, hasta diez por segundo.

## Lo que no puede
Corre encerrada: no ve archivos, ventanas, internet ni otros programas. Tiene 64 MB de memoria y un 5% de un núcleo. Si falla tres veces en cinco minutos queda apagada hasta que toques "Probar de nuevo". Con un juego o la pantalla bloqueada se cierra, y después vuelve.

`dolar/` es un ejemplo entero en C++, con `complemento.hpp`.
