# Piezas para la barra

Una pieza es un programa aparte que le dice a Horyzon qué ícono, qué texto y qué dibujo mostrar. Puede estar en cualquier lenguaje que escriba renglones. Si se cuelga o se cae, la barra sigue.

## La carpeta
Va en `~/.local/share/horyzon/complementos/<nombre>/`, en minúsculas y sin espacios, con el programa y un `pieza.json`:

| Dato | Qué es |
|---|---|
| `api` | `1` |
| `nombre` | hasta 40 letras |
| `icono` | el nombre de un ícono del sistema, nunca un archivo |
| `programa` | el archivo que se abre, adentro de la misma carpeta y con permiso de ejecución |
| `internet` | hasta cuatro direcciones `https://`, exactas. Las baja Horyzon y le pasa el texto, hasta 64 KB |
| `cadaMinutos` | cada cuánto se bajan: 30 si no se dice, 5 como poco |
| `cadaSegundos` | cada cuánto despertarla para que mire algo, hasta 3600. Si no se dice, nunca |
| `sonido` | `true` para recibir cuán fuerte suena cada tono. La tarjeta del permiso lo dice |

Después aparece en el catálogo, en "Hechos por otros". La primera vez, y cada vez que cambia un archivo, se pregunta antes de dejarla correr.

## Lo que se dicen
Un JSON por renglón, de hasta 4 KB. La pieza contesta cada uno en menos de dos segundos.

| Horyzon | La pieza |
|---|---|
| `{"hola":1}` | `{"hola":1}` |
| `{"dato":"internet","direccion":0,"texto":"…"}` | `{"mostrar":{"icono":"…","texto":"…","color":"…","ayuda":"…"}}` |
| `{"dato":"rato"}`, cada `cadaSegundos` | lo mismo |
| `{"dato":"sonido","bandas":[…]}`, hasta 30 por segundo | lo mismo |
| `{"clic":"izquierdo"}`, `medio`, `arriba` o `abajo` | `mostrar`, o `{"listo":true}` si no cambia nada |

`texto` llega a 40 letras y `ayuda`, lo que sale al dejar el mouse encima, a 200. `color` es `texto`, `tenue`, `acento`, `segundo` o `alerta`. También puede mandar `mostrar` sin que le pregunten, hasta diez por segundo.

## Los dibujos
Adentro de `mostrar` puede ir `"dibujo":{"forma":"…","valores":[…]}`. La pieza manda números de 0 a 100 y la barra dibuja, con los colores del tema.

| `forma` | Valores | |
|---|---|---|
| `barras` | 1 a 32 | una al lado de otra, desde abajo |
| `linea` | 2 a 60 | el último es el de la derecha |
| `medidor` | 1 | un círculo que se llena |
| `espectro` | 1 a 32 | barras desde el medio, de un color al otro |

Con dibujo, el ícono sale solo si la pieza lo manda.

El sonido son diez bandas, de grave a agudo, también de 0 a 100. Llegan solo cuando cambian, así que en silencio la pieza duerme. Si tarda en contestar, se saltean las del medio y le llega la última. No llegan si en los ajustes está apagado "Dibujar el sonido".

## Lo que no puede
Corre encerrada: no ve archivos, ventanas, internet ni otros programas. Tiene 64 MB de memoria y un 5% de un núcleo. Si falla tres veces en cinco minutos queda apagada hasta que toques "Probar de nuevo". Con un juego o la pantalla bloqueada se cierra, y después vuelve.

## Ejemplos
Cada uno usa una ayuda que se encarga de los renglones. Va copiada al lado del programa, porque la pieza solo ve su carpeta.

| | Ayuda | Primer renglón | Abre en | Memoria |
|---|---|---|---|---|
| `dolar/`, C++ | `complemento.hpp` | | 0,1 s | 3 MB |
| `euro/`, Lua | `complemento.lua` | `#!/usr/bin/env lua` | 0,2 s | 4 MB |
| `brecha/`, Python | `complemento.py` | `#!/usr/bin/env python3` | 0,6 s | 8 MB |

Y uno de cada dibujo: `inflacion/` (barras, Python), `procesador/` (línea, C++), `memoria/` (medidor, Lua) y `espectro/` (C++). Con música, el espectro gasta un 0,2% de un núcleo, y dibujarlo, casi lo mismo que las rayas que trae Horyzon (3,2% contra 2,9).

Las que miran algo en internet, todas en Python. No piden cuenta ni clave, y cada una gasta 8 MB:

| | Qué muestra | De dónde |
|---|---|---|
| `feriado/` | cuánto falta para el próximo; con un clic, la fecha | [date.nager.at](https://date.nager.at). Para otro país, cambiá `AR` en `pieza.json` y la hora en `feriado.py`. No trae los puentes turísticos |
| `gratis/` | qué juego de PC regalan en Epic o Steam; con la rueda, los demás | [gamerpower.com](https://www.gamerpower.com) |
| `bitcoin/` | el precio y la línea de la semana | [coingecko.com](https://www.coingecko.com) |
| `caidas/` | si se cae Discord, Epic, GitHub o Claude | la página de estado de cada uno. Sirve cualquiera hecha con Statuspage |
| `temblores/` | los del último día en Argentina y Chile | [earthquake.usgs.gov](https://earthquake.usgs.gov), dominio público. Solo los que registra Estados Unidos: los chicos no están |
| `ofertas/` | juegos de Steam buenos y rebajados | [cheapshark.com](https://www.cheapshark.com), con precios de Estados Unidos |
| `precio/` | cuánto sale un juego en Steam, con color si bajó | lo mismo. Cambiá `steamAppID` en `pieza.json` por el número del tuyo |
| `cohetes/` | cuánto falta para el próximo lanzamiento | [thespacedevs.com](https://thespacedevs.com) |
| `uv/` | cuánto quema el sol ahora y a qué hora cuidarse | [open-meteo.com](https://open-meteo.com), gratis si no es para vender. Viene con Buenos Aires |
| `titulares/` | noticias del mundo en castellano | [es.globalvoices.org](https://es.globalvoices.org), con licencia CC BY |
| `plazofijo/` | qué banco paga más, sin ser cliente | [argentinadatos.com](https://argentinadatos.com), con datos del Banco Central |
| `solar/` | si hay tormenta solar, para radioaficionados y auroras | [swpc.noaa.gov](https://www.swpc.noaa.gov), dominio público |

Con un clic o la rueda se pasa al que sigue, en las que tienen varios. Antes de sumar un sitio, fijate que permita usarlo desde un programa: muchos diarios no dejan, y por eso no están.

Encerrada, una pieza no sabe en qué zona horaria está la PC: ve la hora UTC, tres más que en Argentina.

Medido en un Ryzen 7 5700G con esos topes. En Python lo que más tarda son los `import`: una docena de los pesados llega a 2 segundos y 22 MB, y el máximo para abrir es 10 segundos. Solo están las bibliotecas instaladas en el sistema, no las de tu carpeta personal. Lua hay que instalarlo aparte; si falta, la tarjeta lo dice.
