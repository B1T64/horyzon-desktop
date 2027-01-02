// SPDX-License-Identifier: GPL-3.0-only
// El pasto, hoja por hoja: una curva que nace del suelo, con las matas inclinadas para el mismo lado. Cerca es una hoja; lejos, una mata entera.
// Van repartidas parejo en la foto y no en el campo (más cerca, más juntas), y nunca más finas que un punto: si no, titilan y se pierden.
//+ comun
uniform vec2 sitio, tam, corre, rango; uniform float borde, ojo, zoom, horizonte, altoPasto, flores, nieve, brisa; uniform sampler2D tSombra; uniform int tramos, tanda, primera; // primera: con qué hoja empieza este pedazo
out vec4 hoja;
//+ relieve
const float FILO = 1.06, MUY_ANCHO = 1.4;                   // un poco más que lo que entra en la foto, y hasta dónde (radianes)
const float TUPIDO = .35, MATAS = .55, CAMPOS = .06;        // cuánto pasto hay entre las matas; y por metro, matas y manchones de pasto alto
const float ACUESTA = .28, DOBLA = .62;                     // cuánto baja y cuánto se corre la punta de una hoja doblada
const float LUZ_ENTRE = .0095, LUZ_VARIA = .007;            // el ancho de una hoja, respecto de su alto
const float TALLO = .85, FLOR = .93;                        // desde qué parte del tallo se dibuja la flor
float r(int n) { return dado(uvec3(ivec3(gl_InstanceID + primera, tanda, n))); }
void main() {
    gl_Position = vec4(9); hoja = vec4(0);
    float t = rango.x * pow(rango.y / rango.x, r(0)), ancho = 2. * atan(.25 * tam.x / tam.y / zoom) * FILO, a = (r(1) * 2. - 1.) * min(MUY_ANCHO, ancho); vec2 p = vec2(sin(a), cos(a)) * t, m = (p + sitio) * 1000.; // m: en metros
    float hay = enBosque(p).b * (1. - .75 * smoothstep(.1, .5, bosqueEn(p))), punto = t / (tam.y * zoom), lejos = smoothstep(.02, .25, t), mata = ruido(m * MATAS) * .5 + .5, campo = ruido(m * CAMPOS) * .5 + .5; if (r(2) > hay * (TUPIDO + .9 * mata) * smoothstep(rango.y, rango.y * .45, t) * smoothstep(borde * .55, borde, t)) return;
    bool flor = r(3) < flores * smoothstep(.45, .75, ruido(m * .045 + 40.) * .5 + .5) * 2. * (1. - lejos); float H = altoPasto * (.45 + .75 * r(4)) * (.55 + .75 * mata) * (.7 + .6 * campo) * (flor ? 1.25 : 1.) * smoothstep(0., .4, hay), az = ruido(m * .30 + 9.) * 5. + (r(5) - .5) * 4.2;
    float enterrado = texture(tSombra, vec2(p.x / lado + .5, p.y / lado)).b * .001; if (H <= enterrado) return; H = max(H - enterrado, min(1.9 * punto, .0016)); // lo que tapa la nieve no asoma
    vec2 dir = normalize(vec2(sin(az), cos(az)) + vec2(.8, .3) * brisa); float s = float(gl_VertexID / 2) / float(tramos), dobla = .25 + .75 * r(6); if (flor && s > 0.) s = TALLO + .15 * s; // la flor, en la punta de un tallo
    vec3 b = vec3(p.x, altura(p) + enterrado - .00002, p.y), q = b + vec3(0, H * (s - ACUESTA * dobla * s * s), 0) + vec3(dir.x, 0, dir.y) * H * DOBLA * dobla * s * s; vec3 v = normalize(vec3(p.y, 0, -p.x));
    float w = max(altoPasto * (LUZ_ENTRE + LUZ_VARIA * r(7)), punto * mix(.62, 1.1, lejos)) * pow(1. - s, .55); if (flor) w = s > FLOR ? max(.000010 + .000007 * r(7), punto * .9) * (s > .99 ? .45 : 1.) : max(.000002, punto * .4); q += v * w * ((gl_VertexID & 1) == 0 ? -1. : 1.);
    q.y -= curva(t) + ojo; float largo = length(q); vec3 c = q / largo; vec2 k = 2. / (1. + c.z) * zoom * c.xy;
    gl_Position = vec4(vec2(k.x * tam.y / tam.x * 2., (k.y + horizonte) * 2. - 1.) + corre / tam * 2., min(1., largo / rango.y) * 2. - 1., 1);
    hoja = vec4(largo, s, az, min(.99, r(8)) + (flor ? r(9) < .6 ? 1. : 2. : 0.));
}
