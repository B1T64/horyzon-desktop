// SPDX-License-Identifier: GPL-3.0-only
// Un ave lejana: dos alas curvas que se afinan, y el cuerpo. pose: giro, aleteo (-1 a 1), cuánto se ve de costado.
in vec2 q; in vec4 pose; out vec4 sale; uniform vec3 color;
void main() {
    float x = abs(q.x), ala = x < .45 ? x * (.62 * pose.y + .20) : .45 * (.62 * pose.y + .20) + (x - .45) * (.62 * pose.y - .55), cuerda = .085 * pow(max(0., 1. - x), .6) * (1. + .5 * exp(-pow((x - .4) * 5., 2.)));
    float d = max(abs(q.y - ala + cuerda * .4) - cuerda, x - 1.); vec2 c = (q - vec2(pose.z * .05, -.01)) / vec2(.055 + .16 * abs(pose.z), .070); d = min(d, (length(c) - 1.) * .06);
    float f = fwidth(q.x) * .8; sale = vec4(color, 1) * smoothstep(f, -f, d) * .93;
}
