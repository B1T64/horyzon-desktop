// SPDX-License-Identifier: GPL-3.0-only
// El pasto, hoja por hoja: una curva que nace del suelo, con las matas inclinadas para el mismo lado. Cerca es una hoja; lejos, una mata entera.
// Van repartidas parejo en la foto y no en el campo (más cerca, más juntas), y nunca más finas que un punto: si no, titilan y se pierden.
//+ comun
uniform vec2 sitio, tam, corre, rango; uniform float borde, ojo, zoom, horizonte, altoPasto, flores, nieve, brisa; uniform int tramos, tanda, primera; // primera: con qué hoja empieza este pedazo
out vec4 hoja;
//+ relieve
float r(int n) { return dado(uvec3(ivec3(gl_InstanceID + primera, tanda, n))); }
void main() {
    gl_Position = vec4(9); hoja = vec4(0);
    float t = rango.x * pow(rango.y / rango.x, r(0)), ancho = 2. * atan(.25 * tam.x / tam.y / zoom) * 1.06, a = (r(1) * 2. - 1.) * min(1.4, ancho); vec2 p = vec2(sin(a), cos(a)) * t, m = (p + sitio) * 1000.; // m: en metros
    float hay = enBosque(p).b * (1. - .75 * smoothstep(.1, .5, bosqueEn(p))), punto = t / (tam.y * zoom), lejos = smoothstep(.02, .25, t), mata = ruido(m * .55) * .5 + .5, campo = ruido(m * .06) * .5 + .5; if (r(2) > hay * (.35 + .9 * mata) * smoothstep(rango.y, rango.y * .45, t) * smoothstep(borde * .55, borde, t)) return;
    bool flor = r(3) < flores * smoothstep(.45, .75, ruido(m * .045 + 40.) * .5 + .5) * 2. * (1. - lejos); float H = altoPasto * (.45 + .75 * r(4)) * (.55 + .75 * mata) * (.7 + .6 * campo) * (flor ? 1.25 : 1.) * smoothstep(0., .4, hay), az = ruido(m * .30 + 9.) * 5. + (r(5) - .5) * 4.2; H = max(H, min(1.9 * punto, .0016));
    vec2 dir = normalize(vec2(sin(az), cos(az)) + vec2(.8, .3) * brisa); float s = float(gl_VertexID / 2) / float(tramos), dobla = .25 + .75 * r(6); if (flor && s > 0.) s = .85 + .15 * s; // la flor, en la punta de un tallo
    vec3 b = vec3(p.x, altura(p) - .00002, p.y), q = b + vec3(0, H * (s - .28 * dobla * s * s), 0) + vec3(dir.x, 0, dir.y) * H * .62 * dobla * s * s; vec3 v = normalize(vec3(p.y, 0, -p.x));
    float w = max(altoPasto * (.0095 + .007 * r(7)), punto * mix(.62, 1.1, lejos)) * pow(1. - s, .55); if (flor) w = s > .93 ? max(.000010 + .000007 * r(7), punto * .9) * (s > .99 ? .45 : 1.) : max(.000002, punto * .4); q += v * w * ((gl_VertexID & 1) == 0 ? -1. : 1.);
    q.y -= curva(t) + ojo; float largo = length(q); vec3 c = q / largo; vec2 k = 2. / (1. + c.z) * zoom * c.xy;
    gl_Position = vec4(vec2(k.x * tam.y / tam.x * 2., (k.y + horizonte) * 2. - 1.) + corre / tam * 2., min(1., largo / rango.y) * 2. - 1., 1);
    hoja = vec4(largo, s, az, min(.99, r(8)) + (flor ? r(9) < .6 ? 1. : 2. : 0.));
}
