// SPDX-License-Identifier: GPL-3.0-only
// La curva de Hable (2010, Uncharted 2), con sus letras: A hombro, B recta, C su ángulo, D pie, E y F cuánto levanta el pie, W qué luz sale blanca.
const float A = .15, B = .50, C = .10, D = .20, E = .02, F = .30, W = 11.2, DF = .06; // DF es D * F: multiplicado en la placa redondea distinto y cambia algún punto
float pelicula(float x) { return ((x * (A * x + C * B) + D * E) / (x * (A * x + B) + DF)) - E / F; }
const float PANTALLA = 2.2, REVELA = 2.; // la curva de la pantalla, y cuánta luz entra
// Cuánto se ve claro un color, de 0 a 1 y como lo muestra la pantalla: ahí se compara si una parte de la foto ya está lista.
float claro(vec3 c, float expone) { float g = dot(c, GRIS) * expone * REVELA; return pow(clamp(pelicula(g) / pelicula(W), 0., 1.), 1. / PANTALLA); }
