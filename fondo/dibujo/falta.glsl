// SPDX-License-Identifier: GPL-3.0-only
// Un punto por cuadrado de la foto: cuánto le falta para estar lista. La diferencia entre la mitad de las vueltas y todas es, de promedio, lo que se equivoca con todas.
// Manda el peor pedazo de 16 x 16: la punta de un árbol no se pierde en un cuadrado de cielo.
in vec2 uv; out vec4 sale; uniform sampler2D tMitad, tFoto; uniform float expone;
//+ curva
const int CUADRO = 64, PEDAZO = 16; // CUADRO: el de horizonte.cpp
void main() {
    ivec2 desde = ivec2(gl_FragCoord.xy) * CUADRO, tam = textureSize(tFoto, 0); float peor = 0.;
    for (int v = 0; v < CUADRO; v += PEDAZO) for (int u = 0; u < CUADRO; u += PEDAZO) {
        float s = 0.; for (int y = 0; y < PEDAZO; ++y) for (int x = 0; x < PEDAZO; ++x) { ivec2 q = desde + ivec2(u + x, v + y); if (q.x < tam.x && q.y < tam.y) { float e = texelFetch(tMitad, q, 0).r - claro(texelFetch(tFoto, q, 0).rgb, expone); s += e * e; } }
        peor = max(peor, s);
    }
    sale = vec4(sqrt(peor / float(PEDAZO * PEDAZO)));
}
