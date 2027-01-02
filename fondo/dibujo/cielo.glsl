// SPDX-License-Identifier: GPL-3.0-only
// El cielo entero, con la luz del sol y la de la luna.
in vec2 uv; out vec4 sale;
uniform sampler2D tPasa, tRebote;
uniform float ojo;
const int PASOS = 96; const float APRIETA = 1.8; // los pasos, más juntos cerca, que es donde más aire hay
const vec3 AIRE_NOCHE = vec3(.30, .52, 1.); const float BRILLO_NOCHE = 3.6e-8; // el brillo propio del aire, respecto del sol: sin él, la noche sin luna sería negra
void main() {
    float az = (uv.x - .5) * 2. * PI, el = uv.y * uv.y * PI / 2.; vec3 d = vec3(sin(az) * cos(el), sin(el) + 1e-4, cos(az) * cos(el));
    float r = RT + max(ojo, .02), t = corte(r, d.y, RA), antes = 0.; vec3 T = vec3(1), L = vec3(0);
    float ms = dot(d, sol), ml = dot(d, luna);
    for (int i = 0; i < PASOS; ++i) {
        float hasta = t * pow(float(i + 1) / float(PASOS), APRIETA), dt = hasta - antes; vec3 p = vec3(0, r, 0) + d * (antes + dt * .5); antes = hasta;
        float R = length(p), H = max(0., R - RT); vec3 A = aire(H), e = frena(A), n = p / R, S = vec3(0);
        for (int k = 0; k < 2; ++k) {
            vec3 l = k == 0 ? sol : luna; float mu = k == 0 ? ms : ml, m = dot(n, l), E = k == 0 ? 1. : lunaE;
            S += E * (pasa(tPasa, H, m) * (RAY * A.x * 3. / (16. * PI) * (1. + mu * mu) + POLVO() * A.y * polvoFase(mu)) + (RAY * A.x + POLVO() * A.y) * texture(tRebote, vec2(m * .5 + .5, sqrt(H / AIRE))).rgb);
        }
        vec3 paso = exp(-e * dt); L += T * S * (1. - paso) / max(e, 1e-7); T *= paso;
    }
    sale = vec4(L * SOLE + AIRE_NOCHE * BRILLO_NOCHE * SOLE * (1. + 2. * exp(-d.y * 5.)), 1);
}
