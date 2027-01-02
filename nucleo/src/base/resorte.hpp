// SPDX-License-Identifier: GPL-3.0-only
// COPIADO TAL CUAL (pasado de Rust a C++) de niri, src/animation/spring.rs, (C) Ivan Molodetskikh y colaboradores.
// Viene de libadwaita (LGPL-2.1-or-later) y RBBAnimation (MIT, Robert Böhnke).
// Es la solución exacta de la ecuación del resorte: no hay una versión mejor. Lo nuevo es curva().
#pragma once
#include <algorithm>
#include <cmath>
#include <limits>
#include <vector>

namespace horyzon {
struct Resorte {
    double amortiguacion, rigidez, epsilon;
    double desde = 0, hasta = 1, velocidad = 0;

    static constexpr double quieto = 0.0001; // qué parte del recorrido puede faltar para darlo por terminado: el de niri
    static constexpr int tramosDeQt = 10;    // con más, QEasingCurve de Qt 6.10 escribe fuera de su memoria y se cierra la interfaz

    static Resorte de(double proporcion, double rigidez, double epsilon = quieto) {
        return {std::max(proporcion, 0.) * 2. * std::sqrt(std::max(rigidez, 0.)), std::max(rigidez, 0.), std::max(epsilon, 0.)};
    }

    double en(double t) const {
        const double beta = amortiguacion / 2., w0 = std::sqrt(rigidez), x0 = desde - hasta, sobre = std::exp(-beta * t);
        if (std::abs(beta - w0) <= double(std::numeric_limits<float>::epsilon())) return hasta + sobre * (x0 + (beta * x0 + velocidad) * t);
        if (beta < w0) {
            const double w1 = std::sqrt(w0 * w0 - beta * beta);
            return hasta + sobre * (x0 * std::cos(w1 * t) + (beta * x0 + velocidad) / w1 * std::sin(w1 * t));
        }
        const double w2 = std::sqrt(beta * beta - w0 * w0);
        return hasta + sobre * (x0 * std::cosh(w2 * t) + (beta * x0 + velocidad) / w2 * std::sinh(w2 * t));
    }

    // Segundos hasta quedar quieto, para resortes con rebote o críticos (los únicos que usa la interfaz).
    double duracion() const { return amortiguacion <= 0 ? 0 : -std::log(epsilon) / (amortiguacion / 2.); }

    // Tramos Bézier que siguen al resorte: la interfaz se mueve igual que las ventanas sin calcular nada por cuadro.
    // Formato de Easing.BezierSpline de Qt: c1x, c1y, c2x, c2y, x, y por tramo.
    // En un tramo Bézier, cada punto de control está a un tercio del largo, siguiendo la pendiente de su punta.
    std::vector<double> curva(int tramos = tramosDeQt) const {
        constexpr size_t porTramo = 6;
        constexpr int tercio = 3;
        const double total = duracion(), h = 1. / tramos, d = 1e-6; // d: el paso para medir la pendiente
        std::vector<double> v;
        v.reserve(size_t(tramos) * porTramo);
        const auto y = [&](double x) { return (en(x * total) - desde) / (hasta - desde); };
        const auto pend = [&](double x) { return (y(x + d) - y(std::max(0., x - d))) / (x < d ? d + x : 2 * d); };
        for (int i = 0; i < tramos; ++i) {
            const double a = i * h, b = i + 1 == tramos ? 1. : a + h;
            const double yb = i + 1 == tramos ? 1. : y(b);
            v.insert(v.end(), {a + h / tercio, y(a) + pend(a) * h / tercio, b - h / tercio, yb - pend(b) * h / tercio, b, yb});
        }
        return v;
    }
};
}
