// SPDX-License-Identifier: GPL-3.0-only
// Un día en que no cae nada: lo mismo que lluvia.glsl, sin hacer nada.
const bool LLUEVE = false;
const float SOL_TAPADO = 1., fuerzaCae = 0., mojada = 0., PICADA = 0., LEJOS_GRIS = 0., ROCA_MOJADA = 1., TIERRA_MOJADA = 1., HOJA_MOJADA = 1., TAPA_PASTO = 0.;
vec3 cieloGris() { return vec3(0); }
vec3 cortina(vec3 c, vec3 o, vec3 d, float t) { return c; }
vec3 espeja(vec3 c, vec3 n, vec3 d, float charco, float abierto) { return c; }
float charcos(vec2 q, float lisa, float junta) { return 0.; }
vec2 anillos(vec2 m, float t) { return vec2(0); }
