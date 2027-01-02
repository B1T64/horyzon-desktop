// SPDX-License-Identifier: GPL-3.0-only
// Las gotas y los copos de adelante, uno por uno. Cada uno deja una raya: lo que cae mientras la cámara está abierta. Van en capas, de cerca a lejos; los de más atrás son la cortina gris (escena.glsl).
in vec2 uv; out vec4 sale;
uniform vec2 tam; uniform float zoom, cuantas, baja, minimo, cruza, claro; uniform int nieva; // cuántas por m³; cómo bajan con el tamaño, en 1/mm; la más chica, en mm; viento de costado, en m/s; la luz de alrededor
const int CAPAS = 6; const float CERCA = 1.5, CRECE = 1.6;      // metros a la primera capa, y cuánto más lejos está cada una
const float ABIERTA = 1. / 500., SE_NOTA = 2.2, LENTE = 2.2;                   // segundos que queda abierta la cámara; cuánto más se ve cada una que en la cuenta, a ojo; y el agujero por donde entra la luz, en mm: cerca, sale borroso
const float LARGA = 1.25, VARIAS = .5;                          // el casillero, en largos de la raya más larga; y en cuántos hay una, como mucho
float cae(float d, float ancho) { return nieva > 0 ? .79 * pow(ancho, .27) : 9.65 - 10.3 * exp(-.6 * d); } // m/s. Lluvia: Atlas y otros, 1973. Copos: Locatelli y Hobbs, 1974
void main() {
    vec2 p = (gl_FragCoord.xy - .5 * tam); float junta = 0., foco = zoom * tam.y; // junta: cuánto tapan entre todas; foco: puntos por radián
    for (int k = 0; k < CAPAS; ++k) {
        float z = CERCA * pow(CRECE, float(k)), gordo = z * (CRECE - 1.), porM = foco / z; // puntos por metro a esa distancia
        vec2 corre = vec2(cruza, -(nieva > 0 ? 1.1 : 7.)) * ABIERTA, e = normalize(corre); float raya = length(corre) * porM + 3.;
        float alto = raya * LARGA * 1.6, area = VARIAS / max(1e-9, cuantas * gordo / (porM * porM)), lado = clamp(area / alto, 3., 400.), hay = min(1., cuantas * gordo / (porM * porM) * lado * alto);
        vec2 q = vec2(dot(p, vec2(-e.y, e.x)), dot(p, e)); q.y += dado(uvec3(ivec3(int(floor(q.x / lado)), k, 91))) * alto; vec2 c = floor(q / vec2(lado, alto)); uvec3 s = uvec3(ivec3(ivec2(c), 60 + k)); // girado para donde caen
        if (dado(s) > hay) continue;
        float d = minimo - log(1. - .98 * dado(s + 1u)) / baja, w = nieva > 0 ? min(12., pow(PI / 6. * d * d * d / .037, 1. / 1.9)) : d, v = cae(d, w); vec2 mueve = vec2(cruza, -v) * ABIERTA * porM; // las chicas, más lentas, se inclinan más
        float grueso = max(1., sqrt(w * w + LENTE * LENTE) * .001 * porM), largo = length(mueve), lleno = w * .001 * porM / grueso; vec2 m = vec2(dot(mueve, vec2(-e.y, e.x)), dot(mueve, e));
        vec2 medio = (c + vec2(mix(.3, .7, dado(s + 2u)), mix(.35, .65, dado(s + 3u)))) * vec2(lado, alto), a = q - medio; float t = clamp(dot(a, m) / max(1e-4, dot(m, m)), -.5, .5), lejos = length(a - m * t);
        float tarda = w * .001 * porM / max(largo, w * .001 * porM); // qué parte del tiempo tapó cada punto: por eso casi son transparentes (Garg y Nayar, 2007)
        junta += (1. - junta) * min(1., SE_NOTA * tarda * lleno * (nieva > 0 ? lleno : 1.)) * smoothstep(grueso * .5 + .6, nieva > 0 ? 0. : grueso * .5 - .6, lejos);
    }
    sale = vec4(vec3(claro), junta);
}
