// SPDX-License-Identifier: GPL-3.0-only
// De luz a pantalla: resplandor, curva de película (Hable), contraste, y un grano mínimo para que el degradé no haga escalones.
in vec2 uv; out vec4 sale; uniform sampler2D tFoto, tBrillo; uniform float expone, satura; uniform vec3 blanco;
float pelicula(float x) { return ((x * (.15 * x + .05) + .004) / (x * (.15 * x + .5) + .06)) - .02 / .3; }
void main() {
    vec3 c = (texture(tFoto, uv).rgb + texture(tBrillo, uv).rgb) * expone * blanco; float g = dot(c, vec3(.2126, .7152, .0722));
    c = mix(c, vec3(1., .94, .84) * g, .85 * smoothstep(1.2, 9., g)); vec2 u = uv - .5; c = max(vec3(0), g + (c - g) * satura) * (1. - .35 * dot(u, u)) * 2.;
    for (int i = 0; i < 3; ++i) { float b = pow(clamp(pelicula(c[i]) / pelicula(11.2), 0., 1.), 1. / 2.2); c[i] = mix(b, b * b * (3. - 2. * b), .5); }
    uvec3 q = uvec3(gl_FragCoord.xy, 5); sale = vec4(c + (dado(q) + dado(q + 77u) - 1.) * .0035, 1);
}
