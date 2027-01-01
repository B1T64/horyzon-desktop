// SPDX-License-Identifier: GPL-3.0-only
// Un árbol armado de a pedacitos, uno por instancia: primero la madera (tronco y ramas), después las hojas. Mide 1 de alto; se lo dibuja visto desde una altura dada.
//+ comun
uniform int especie, variante, maderas; uniform float eleva, ancho, fino; // fino: cuánto más grandes las hojas cuando van menos
out vec2 q; out vec3 normal; out vec3 datos; // q: de -1 a 1 en la hoja; datos: tono, cuánto cielo ve, y si es madera
uint n_; float r() { return dado(uvec3(gl_InstanceID, variante * 16 + especie, int(n_++))); } // un número distinto cada vez, para esta hoja
float fijo(int a, int b) { return dado(uvec3(ivec3(a * 131 + b, variante * 16 + especie, 977))); } // y uno igual para todas las hojas de esa rama
vec3 rumbo(float a) { return vec3(sin(a), 0, cos(a)); }
vec3 bola() { float y = r() * 2. - 1., a = r() * 2. * PI; return rumbo(a) * sqrt(1. - y * y) + vec3(0, y, 0); }

// Las bolsas de hojas de la copa: dónde está cada una (xyz) y qué tamaño tiene.
int bolsas() { return especie == 1 ? 24 : especie == 2 ? 13 : especie == 4 ? 9 : especie == 5 ? 16 : 7; }
vec4 bolsa(int i) {
    float f = (float(i) + .5) / float(bolsas()), a = float(i) * 2.4 + fijo(i, 1) * 1.2, x = fijo(i, 2), z = fijo(i, 3);
    if (especie == 1) { float y = mix(.34, .84, f), R = .29 * sqrt(max(.05, 1. - pow((y - .56) / .34, 2.))); return vec4(rumbo(a) * R * (.55 + .5 * x) + vec3(0, y, 0), .085 + .065 * z); } // roble
    if (especie == 2) { float y = mix(.26, .93, f); return vec4(rumbo(a) * .095 * (.4 + x) * sin(PI * min(1., (1.05 - y) * 1.15)) + vec3(0, y, 0), .055 + .045 * z * (1.3 - y)); } // abedul
    if (especie == 4) return vec4(rumbo(a) * .46 * sqrt(f) + vec3(0, .86 - .14 * f + .08 * x, 0), .13 + .06 * z); // acacia: un techo
    if (especie == 5) { float y = mix(.08, .93, f); return vec4(rumbo(a) * .03 * x + vec3(0, y, 0), (.085 + .02 * z) * pow(1.02 - y, .45)); } // ciprés
    return vec4(rumbo(a) * .42 * sqrt(f) + vec3(0, .30 + .30 * x * (1.2 - f), 0), .24 + .14 * z); // arbusto
}
// Las ramas de una bolsa nacen en el tronco y suben curvas.
vec3 tronco(float y) { float c = especie == 3 ? .16 * (fijo(1, 7) - .5) : .05 * (fijo(1, 7) - .5); return vec3(c * y * y * 2., y, c * .6 * sin(y * 4.) * y); }
float copa() { return especie == 3 ? .84 : especie == 4 ? .42 : especie == 0 ? .97 : especie == 6 ? .02 : .80; } // hasta dónde llega el tronco

void main() {
    n_ = 0u; vec2 e = vec2(gl_VertexID & 1, gl_VertexID >> 1); q = e * 2. - 1.;
    float ce = cos(eleva), se = sin(eleva); vec3 D = vec3(0, -se, ce), U = vec3(0, ce, se), R = vec3(1, 0, 0), p, a, b; // el que mira; para arriba; a la derecha
    if (gl_InstanceID < maderas) {
        int i = gl_InstanceID; vec3 p0, p1; float g0, g1, grosor = especie == 3 ? .018 : especie == 2 ? .012 : .019;
        if (i < 10) { float y0 = copa() * float(i) / 10., y1 = copa() * float(i + 1) / 10.; p0 = tronco(y0); p1 = tronco(y1); g0 = grosor * (1.1 - y0 * (especie == 3 ? .35 : .95)) + .008 * exp(-y0 * 30.); g1 = grosor * (1.1 - y1 * (especie == 3 ? .35 : .95)) + .008 * exp(-y1 * 30.); }
        else { int k = (i - 10) / 3, s = (i - 10) % 3; if (especie == 0 || especie == 3 || k >= bolsas()) { gl_Position = vec4(9); return; }
            vec4 w = bolsa(k); float y = especie == 4 ? .12 + .28 * fijo(k, 5) : min(copa(), w.y * .62); vec3 A = tronco(y), B = w.xyz, C = mix(A, B, .5) + vec3(0, especie == 4 ? .02 : -.03, 0); float t0 = float(s) / 3., t1 = float(s + 1) / 3.;
            p0 = mix(mix(A, C, t0), mix(C, B, t0), t0); p1 = mix(mix(A, C, t1), mix(C, B, t1), t1); g0 = grosor * .48 * (1. - t0 * .7); g1 = grosor * .48 * (1. - t1 * .7); }
        vec3 c = normalize(cross(p1 - p0, D) + 1e-6); p = mix(p0, p1, e.y) + c * q.x * mix(g0, g1, e.y); normal = c * q.x * .9 - D * sqrt(1. - .8 * q.x * q.x); datos = vec3(.35 + .5 * fract(p.y * 23.), .75, 1);
    } else if (especie == 0) { // abeto: pisos de ramas que caen, más cortas arriba
        float y = 1. - sqrt(r() * .985 + .004) * .93; int piso = int(y * 23.), rama = int(r() * 9.); y = (float(piso) + .9 * fijo(piso, rama)) / 23.;
        float az = (float(rama) + fijo(piso, 20) + .5 * fijo(piso, rama + 30)) * PI / 4.5, L = .215 * pow(1.01 - y, .80) * (.72 + .42 * fijo(piso, rama + 50)) + .008, s = sqrt(r()), cae = mix(.42, -.35, y); vec3 v = rumbo(az), l = vec3(v.z, 0, -v.x);
        float lado = (r() * 2. - 1.) * (1.02 - s) * L * .48; p = tronco(y) + v * L * s + l * lado - vec3(0, L * (cae * s + .22 * s * s) + abs(lado) * .25, 0) + vec3(0, r() * .012 - .009, 0);
        a = normalize(v + l * sign(lado) * .7 - vec3(0, cae + .2, 0)) * (.0085 + .008 * r()) * fino; b = normalize(cross(a, D) + 1e-6) * .0024 * fino; p += a * q.y + b * q.x;
        normal = normalize(v * .62 + vec3(0, .62, 0) + bola() * .38); datos = vec3(r() * .7 + .3 * s, mix(.16, 1., s * s) * mix(.72, 1., y), 0);
    } else if (especie == 3) { // palmera: hojas largas que se doblan, con flecos colgando
        int h = int(r() * 19.); float az = float(h) * 2.4 + fijo(h, 1), s = r(), sube = mix(.62, -.25, fijo(h, 2)), L = .36 * (.8 + .3 * fijo(h, 3)); vec3 v = rumbo(az), l = vec3(v.z, 0, -v.x); float m = r() < .5 ? -1. : 1.;
        p = tronco(.84) + v * L * s * (1. - .18 * s) + vec3(0, L * (sube * s - (.62 + .4 * sube) * s * s), 0); a = normalize(l * m * .75 + v * .55 - vec3(0, .55 + .3 * s, 0)) * .050 * sin(PI * min(1., s * .9 + .12)); b = normalize(cross(a, D) + 1e-6) * .0042;
        p += a * (q.y + 1.) + b * q.x; normal = normalize(vec3(0, .85, 0) + v * .35 + l * m * .35 + bola() * .2); datos = vec3(r() * .7 + .2, mix(.45, 1., s), 0);
    } else { // las demás: bolsas de hojas
        vec4 w = bolsa(int(r() * float(bolsas()))); vec3 v = bola(), forma = especie == 4 ? vec3(1.25, .30, 1.25) : especie == 5 ? vec3(1, 1.7, 1) : vec3(1, .82, 1); float hondo = .62 + .46 * sqrt(r()) + .16 * (r() - .5); if (v.y < -.5 && r() < .7) v.y = -v.y;
        p = w.xyz + v * w.w * forma * hondo; vec3 medio = vec3(0, especie == 1 ? .50 : especie == 4 ? .60 : especie == 6 ? .05 : p.y - .05, 0); float k = especie == 2 ? .0085 : especie == 6 ? .034 : especie == 5 ? .0095 : .0125; k *= fino * .8;
        a = bola(); a = normalize(a - D * dot(a, D) * .8 + 1e-6) * k * (.8 + .6 * r()); b = normalize(cross(a, D) + 1e-6) * k * .62; p += a * q.y + b * q.x; p.y = max(p.y, .004);
        normal = normalize(v / forma * .8 + normalize(p - medio) * .65 + bola() * .35); datos = vec3(r(), smoothstep(.55, 1.05, hondo) * .75 * smoothstep(-.9, .5, v.y) + .25, 0);
    }
    float x = dot(p, R), y = dot(p, U), z = dot(p, D); normal = vec3(dot(normal, R), dot(normal, U), -dot(normal, D));
    gl_Position = vec4(x / ancho, (y + ancho * se) / (ce + 2. * ancho * se) * 2. - 1., z * .6, 1);
}
