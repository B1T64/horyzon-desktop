// SPDX-License-Identifier: GPL-3.0-only
// Los datos de cada lugar y de cada clima: acá se agrega uno nuevo, sin tocar la cuenta.
#pragma once
#include "astros.hpp"
#include <array>

namespace lugar {
using astros::V;

enum Forma { Mar, Islas, Lago, Costa, Sierras, Pradera, Dunas, Mesas, Volcan, Banado, Fiordo, Acantilado, Formas };
enum Clima { Templado, Boreal, Otonal, Nevado, Seco, Tropical, Arido, Climas };
enum Especie { Abeto, Roble, Abedul, Palmera, Acacia, Cipres, Arbusto, Especies };

// ancho: medio ancho de la copa respecto del alto; de qué alto a qué alto crecen, en km.
struct Planta { double ancho, bajo, alto; V tronco; };
inline constexpr std::array<Planta, Especies> plantas{{
    {.23, .011, .027, {.070, .052, .038}}, {.47, .010, .019, {.075, .060, .046}}, {.20, .011, .021, {.42, .40, .36}}, {.42, .008, .016, {.115, .090, .066}},
    {.66, .006, .011, {.085, .066, .048}}, {.13, .009, .020, {.080, .060, .045}}, {.80, .0012, .0034, {.060, .048, .036}},
}};

// peso: cuánto sale (suman 1). alto: a cuánto del suelo se mira, en km; menos de cero: desde arriba del cerro más cercano. horizonte: a qué altura de la foto queda.
// arboleda: cuánto del bosque del clima crece acá; sueltos: lo mismo, con los árboles solos. pasto: cuántas veces más alto (0: no hay). estratos: cuánto se ven las capas de la piedra. piedras, orilla: qué parte de los lugares donde entra una piedra suelta la tiene, en el campo y al borde del agua.
struct Datos_forma { double peso, alto, horizonte, nieve; bool agua, lluvia; double arboleda, sueltos, pasto, estratos, piedras, orilla; std::array<double, Climas> climas; }; // climas: cuánto le toca a cada uno
//                peso  alto  horiz nieve agua  lluvia arbol suel pasto estr pied oril  Templ Boreal Otoño Nevado Seco Tropi Árido
inline constexpr std::array<Datos_forma, Formas> formas{{
    /* Mar        */ {.07, .014, .34, 0, true, false, 1, 1, 0, .12, 0, 0, {1, 0, 0, 0, 0, 0, 0}},
    /* Islas      */ {.09, .014, .34, 0, true, true, 1, 1, 1, .12, .02, .5, {.25, .10, 0, .10, .20, .35, 0}},
    /* Lago       */ {.13, .030, .34, 0, true, true, 1, 1, 1, .12, .05, .9, {.30, .25, .25, .20, 0, 0, 0}},
    /* Costa      */ {.09, .075, .34, 0, true, true, 1, 1, 1, .12, .01, .35, {.35, .10, .10, 0, .25, .20, 0}},
    /* Sierras    */ {.12, -1, .46, .5, false, true, 1, 2, 1, .12, .08, 0, {.30, .25, .20, .15, .10, 0, 0}},
    /* Pradera    */ {.15, .0022, .36, .2, false, true, .55, 1, 1, .12, .035, 0, {.34, .16, .20, .08, .22, 0, 0}},
    /* Dunas      */ {.06, .012, .36, 9, false, false, 1, .07, 0, .12, 0, 0, {0, 0, 0, 0, 0, 0, 1}},
    /* Mesas      */ {.07, .030, .36, 9, false, false, 1, 1, 1, 1, .22, 0, {0, 0, 0, 0, .25, 0, .75}},
    /* Volcán     */ {.06, .020, .30, .6, true, true, 1, 1, 1, .12, .06, .8, {.25, .20, .10, .15, 0, .30, 0}},
    /* Bañado     */ {.06, .008, .36, 9, true, false, 0, 1, 2.6, .12, 0, 0, {.40, 0, .25, 0, .15, .20, 0}},
    /* Fiordo     */ {.06, .025, .32, -.15, true, true, 1, 1, 1, .12, .1, 1, {.25, .40, .15, .20, 0, 0, 0}},
    /* Acantilado */ {.04, .0030, .38, 0, true, true, .35, 1, 1, .7, .05, 0, {.60, 0, .10, 0, .30, 0, 0}},
}};

// Las nubes: cuánto cubren, de tanto a tanto; a qué altura empiezan y qué tan altas son (km); y entre qué distancias aparecen: más cerca, el cielo de arriba queda abierto.
enum Nubes { Despejado, Pocas, Muchas, Manto, TiposDeNubes };
struct Datos_nubes { double hasta, cubre, varia, base, alto, abierto, lleno; }; // hasta: la suma de qué tan seguido sale cada una
inline constexpr std::array<Datos_nubes, TiposDeNubes> cielos{{
    /* Despejado */ {.22, 0, 0, 1.3, .8, 1, 4}, /* Pocas */ {.62, .30, .10, 1.3, 1.5, 3, 12}, /* Muchas */ {.90, .44, .10, 1.3, 2.4, 1, 9}, /* Manto */ {1, .50, .08, 1.5, .8, 1, 4},
}};

// Dos especies por clima, cada una con dos colores de hoja entre los que varía. mezcla: cuánto hay de la segunda. bosque: cuánto crece; sueltos: los árboles sueltos en el campo.
struct Datos_clima {
    Especie a, b; double mezcla; V a1, a2, b1, b2; double bosque, sueltos;
    V pasto, seco; double sequia, altoPasto, flores; // el pasto verde y el seco, cuánto hay de seco, y el alto en km
    V roca1, roca2; double nieve, nevado;            // cuánto sube o baja la nieve; cuánta hay arriba de los árboles y el pasto
};
inline constexpr std::array<Datos_clima, Climas> climas{{
    /* Templado */ {Abeto, Roble, .55, {.018, .034, .016}, {.034, .050, .020}, {.032, .054, .014}, {.060, .074, .020}, 1, .02, {.050, .084, .022}, {.14, .130, .050}, .20, .00042, .035, {.125, .110, .100}, {.20, .175, .15}, 0, 0},
    /* Boreal   */ {Abeto, Abedul, .25, {.014, .028, .017}, {.026, .042, .020}, {.050, .068, .018}, {.090, .095, .025}, 1, .04, {.062, .074, .030}, {.13, .100, .050}, .40, .00030, .02, {.110, .108, .108}, {.18, .175, .17}, -.35, 0},
    /* Otoñal   */ {Abedul, Roble, .60, {.200, .130, .016}, {.160, .070, .012}, {.170, .060, .012}, {.110, .030, .010}, 1, .03, {.090, .085, .030}, {.18, .130, .055}, .55, .00042, .004, {.120, .108, .100}, {.19, .170, .15}, -.10, 0},
    /* Nevado   */ {Abeto, Abeto, 0, {.016, .028, .018}, {.026, .036, .022}, {.016, .028, .018}, {.026, .036, .022}, 1, .03, {.110, .100, .060}, {.20, .165, .10}, .80, .00022, 0, {.095, .095, .100}, {.16, .160, .165}, -4, .6},
    /* Seco     */ {Acacia, Cipres, .22, {.060, .066, .022}, {.085, .080, .030}, {.018, .032, .014}, {.028, .040, .018}, .30, .07, {.130, .115, .040}, {.27, .200, .085}, .70, .00055, .006, {.170, .125, .090}, {.26, .205, .15}, .8, 0},
    /* Tropical */ {Palmera, Roble, .55, {.030, .060, .014}, {.060, .085, .020}, {.018, .046, .010}, {.040, .070, .014}, 1, .05, {.045, .090, .018}, {.11, .120, .035}, .12, .00050, .02, {.085, .078, .070}, {.14, .130, .11}, 9, 0},
    /* Árido    */ {Arbusto, Arbusto, 0, {.060, .066, .034}, {.095, .090, .050}, {.060, .066, .034}, {.095, .090, .050}, 0, .22, {.150, .130, .055}, {.26, .195, .095}, .80, .00030, 0, {.230, .105, .055}, {.36, .190, .105}, 9, 0},
}};
}
