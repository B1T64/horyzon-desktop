// SPDX-License-Identifier: GPL-3.0-only
// De luz a pantalla: resplandor, curva de película (Hable), contraste, y un grano mínimo para que el degradé no haga escalones.
in vec2 uv; out vec4 sale; uniform sampler2D tFoto, tBrillo; uniform float expone, satura; uniform vec3 blanco;
//+ curva
const float CONTRASTE = .5, ESQUINAS = .35; // cuánto se marca; cuánto se oscurecen las esquinas
const float GRANO = .0035;                                               // menos de un escalón de los 256: no se ve, pero los borra
const vec3 ENCANDILA = vec3(1., .94, .84);                               // a qué color tira lo que se pasa de claro
void main() {
    vec3 c = (texture(tFoto, uv).rgb + texture(tBrillo, uv).rgb) * expone * blanco; float g = dot(c, GRIS);
    c = mix(c, ENCANDILA * g, .85 * smoothstep(1.2, 9., g)); vec2 u = uv - .5; c = max(vec3(0), g + (c - g) * satura) * (1. - ESQUINAS * dot(u, u)) * REVELA;
    for (int i = 0; i < 3; ++i) { float b = pow(clamp(pelicula(c[i]) / pelicula(W), 0., 1.), 1. / PANTALLA); c[i] = mix(b, b * b * (3. - 2. * b), CONTRASTE); }
    uvec3 q = uvec3(gl_FragCoord.xy, 5); sale = vec4(c + (dado(q) + dado(q + 77u) - 1.) * GRANO, 1);
}
