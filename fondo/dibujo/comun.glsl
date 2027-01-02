// SPDX-License-Identifier: GPL-3.0-only
// Lo que usan todas las pasadas. Distancias en kilómetros; x a la derecha, y arriba, z hacia adelante.
precision highp float; precision highp int; precision highp sampler2D; precision highp sampler3D;
#define PI 3.14159265
uniform vec3 sol, luna;      // hacia dónde están
uniform float lunaE;         // luz de la luna respecto de la del sol
uniform float bruma;         // 1 = aire limpio

// El aire de la Tierra, con los datos de Hillaire (2020), menos el polvo, que se eligió mirando. Lo que frena, por km y para rojo, verde y azul.
const float AIRE = 100., RT = 6360., RA = RT + AIRE;             // radio de la Tierra, y hasta dónde hay aire
const vec3 RAY = vec3(5.802e-3, 13.558e-3, 33.1e-3);             // las moléculas: por esto el cielo es azul
const vec3 OZO = vec3(.650e-3, 1.881e-3, .085e-3);               // el ozono: por esto sigue azul al anochecer
const float POLVO_LIMPIO = 3.0e-3, POLVO_TRAGA = 1.11;           // el polvo de un día limpio, y cuánto más frena que lo que desvía
const float BAJA_AIRE = 8., BAJA_POLVO = 1.2;                    // a qué altura queda la tercera parte de cada uno
const float OZONO_MEDIO = 25., OZONO_ANCHO = 15.;                // la capa de ozono
const float POLVO_ADELANTE = .78;                                // cuánto manda el polvo la luz para adelante: más alto, halo más chico alrededor del sol
const float BORDE_SOL = .0045;                                   // medio sol, en radianes: lo que tarda en taparlo el horizonte
const vec3 GRIS = vec3(.2126, .7152, .0722);                     // cuánto pesa cada color en lo que se ve claro (Rec. 709)
const float ESCALONES = 8.; // cuán acostada está una hoja de pasto viaja en las vueltas enteras de su ángulo: así no hace falta otra tela
uniform float SOLE; // la luz del sol; de noche se sube todo junto, que si no los números quedan demasiado chicos

// Un número al azar parejo, siempre el mismo para la misma cuenta. Las constantes no significan nada: son impares grandes, que desparraman bien los bits.
float dado(uvec3 q) { q *= uvec3(1597334677u, 3812015801u, 2798796415u); uint n = (q.x ^ q.y ^ q.z) * 1597334677u; n ^= n >> 15; n *= 2246822519u; n ^= n >> 13; return float(n >> 8) / 16777216.; }
float dado2(vec2 p) { return dado(uvec3(ivec3(ivec2(floor(p)), 7))); }
// Ruido suave y sus pendientes (x: valor; yz: hacia dónde sube).
vec3 ruidod(vec2 p) {
    vec2 i = floor(p), f = p - i, u = f * f * f * (f * (f * 6. - 15.) + 10.), du = 30. * f * f * (f * (f - 2.) + 1.);
    float a = dado2(i), b = dado2(i + vec2(1, 0)), c = dado2(i + vec2(0, 1)), d = dado2(i + vec2(1, 1));
    return vec3(a + (b - a) * u.x + (c - a) * u.y + (a - b - c + d) * u.x * u.y, du * (vec2(b - a, c - a) + (a - b - c + d) * u.yx)) * 2. - vec3(1, 0, 0);
}
const float MAPA = 4096.; // puntos por lado del mapa de alturas: el mismo que «mapa» en horizonte.cpp
const float SIN_SOL = -.02; // con el sol más abajo que esto (1 grado), ya no llega luz directa
float ruido(vec2 p) { return ruidod(p).x; }
const mat2 GIRA = mat2(.8, -.6, .6, .8); // 37 grados, con números redondos (3-4-5)
const float MAS_FINO = 2.03, CORRE = 17.3; // cada capa de ruido, el doble de fina y corrida: justo el doble haría coincidir las cuadrículas
float nube(vec2 p, int n) { float s = 0., a = .5; for (int i = 0; i < n; ++i) { s += a * ruido(p); p = GIRA * p * MAS_FINO + CORRE; a *= .5; } return s; }
float remapa(float v, float a, float b, float c, float d) { return c + (v - a) / (b - a) * (d - c); }

// El aire: cuánto hay a cada altura, y lo que frena.
vec3 aire(float h) { return vec3(exp(-h / BAJA_AIRE), exp(-h / BAJA_POLVO), max(0., 1. - abs(h - OZONO_MEDIO) / OZONO_ANCHO)); }
float POLVO() { return POLVO_LIMPIO * bruma; }
vec3 frena(vec3 a) { return RAY * a.x + POLVO() * POLVO_TRAGA * a.y + OZO * a.z; }
float corte(float r, float mu, float R) { float q = r * r * (mu * mu - 1.) + R * R; return q < 0. ? -1. : -r * mu + sqrt(q); }
bool tapaTierra(float r, float mu) { return mu < 0. && r * r * (mu * mu - 1.) + RT * RT > 0.; }
// Tabla de cuánta luz atraviesa el aire: x = ángulo desde el horizonte de esa altura, y = altura.
float muHorizonte(float h) { float q = RT / (RT + h); return -sqrt(max(0., 1. - q * q)); }
vec3 pasa(sampler2D t, float h, float mu) {
    float s = mu - muHorizonte(h);
    return texture(t, vec2(sqrt(max(0., s) / (1. - muHorizonte(h))), sqrt(clamp(h / AIRE, 0., 1.)))).rgb * smoothstep(-BORDE_SOL, BORDE_SOL, s);
}
// Tabla del cielo: x = rumbo, y = altura (más detalle cerca del horizonte).
vec2 enCielo(vec3 d) { return vec2(atan(d.x, d.z) / (2. * PI) + .5, sqrt(asin(clamp(d.y, 0., 1.)) / (PI / 2.))); }
// Hacia dónde desvía la luz una gota (Henyey y Greenstein) o el polvo (Cornette y Shanks). g: de -1, todo para atrás, a 1, todo para adelante.
float hg(float mu, float g) { return (1. - g * g) / (4. * PI * pow(1. + g * g - 2. * g * mu, 1.5)); }
float polvoFase(float mu) { const float g = POLVO_ADELANTE; return 3. / (8. * PI) * (1. - g * g) * (1. + mu * mu) / ((2. + g * g) * pow(1. + g * g - 2. * g * mu, 1.5)); }
// Dónde crece bosque: ni muy empinado, ni más alto que el límite, ni en la playa. k y k2 son las manchas, grandes y chicas.
const float LLANO_BOSQUE = .80, LLANO_PASTO = .74; // desde qué tan llano (1 = del todo) crece cada uno
float hayBosque(float h, float lisa, float k, float k2, float limite, float orilla) { return smoothstep(LLANO_BOSQUE, .90, lisa + k2 * .07) * smoothstep(limite * .72, limite * .5, h + k * .16) * smoothstep(-.18, .12, k + .1) * smoothstep(orilla, orilla * 2.5, h); }
