// SPDX-License-Identifier: GPL-3.0-only
// La luz que rebota muchas veces en el aire (Hillaire 2020): x = altura del sol, y = altura del lugar.
in vec2 uv; out vec4 sale;
uniform sampler2D tPasa;
const int RUMBOS = 64, PASOS = 24; const float GIRO = 2.399963, SUELO = .12; // ángulo de oro: reparte los rumbos parejo; y cuánta luz devuelve el suelo
void main() {
    float h = uv.y * uv.y * AIRE + .001, ms = uv.x * 2. - 1.; vec3 s = vec3(sqrt(max(0., 1. - ms * ms)), ms, 0), L = vec3(0), f = vec3(0);
    float r = RT + h;
    for (int i = 0; i < RUMBOS; ++i) {
        float y = 1. - (float(i) + .5) / float(RUMBOS / 2), a = float(i) * GIRO; vec3 d = vec3(sqrt(1. - y * y) * cos(a), y, sqrt(1. - y * y) * sin(a));
        bool piso = tapaTierra(r, y); float q = r * r * (y * y - 1.) + RT * RT, t = piso ? -r * y - sqrt(q) : corte(r, y, RA), dt = t / float(PASOS); vec3 T = vec3(1);
        for (int k = 0; k < PASOS; ++k) {
            vec3 p = vec3(0, r, 0) + d * (float(k) + .5) * dt; float R = length(p), H = R - RT; vec3 A = aire(H), e = frena(A), S = RAY * A.x + POLVO() * A.y, paso = exp(-e * dt);
            vec3 I = T * S * (1. - paso) / max(e, 1e-7);
            L += I * pasa(tPasa, H, dot(p / R, s)) / (4. * PI); f += I; T *= paso;
        }
        if (piso) { vec3 p = vec3(0, r, 0) + d * t; float m = dot(normalize(p), s); L += T * pasa(tPasa, 0., m) * max(0., m) * SUELO / PI; }
    }
    sale = vec4(L / float(RUMBOS) / (1. - f / float(RUMBOS)), 1);
}
