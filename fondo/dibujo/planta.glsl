// SPDX-License-Identifier: GPL-3.0-only
// Cada hoja o rama del árbol: la forma (hacia dónde mira) en una imagen, y el tono y cuánto cielo ve en otra.
in vec2 q; in vec3 normal; in vec3 datos; layout(location = 0) out vec4 forma; layout(location = 1) out vec4 hoja;
void main() { if (datos.z < .5 && dot(q, q) > 1.) discard; forma = vec4(normalize(normal) * .5 + .5, 1); hoja = vec4(datos, 1); }
