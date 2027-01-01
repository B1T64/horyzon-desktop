// SPDX-License-Identifier: GPL-3.0-only
// Miles de años de lluvia sobre un mapa de alturas: cada punto manda su agua a la bajada más empinada, y los ríos cavan más cuanta más agua juntan.
// La cuenta es la de los geólogos ("stream power"), resuelta de abajo hacia arriba como Braun y Willett (2013): con pasos largos no explota.
// Los pozos se llenan desde los bordes, como en Barnes (2014): así toda el agua llega al mar, y quedan valles de fondo plano.
#pragma once
#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <queue>
#include <utility>
#include <vector>

namespace erosion {
using Alturas = std::vector<float>; // n x n, en km

struct Lluvia { double cava = .08, levanta = .20, talud = 1.6; }; // cuánto cava el agua; cuánto vuelve a subir la montaña en cada paso; lo más empinado que aguanta la piedra

inline Alturas achicar(const Alturas &h, int n) { // a la mitad
    const int m = n / 2; Alturas r(size_t(m) * size_t(m));
    for (int y = 0; y < m; ++y) for (int x = 0; x < m; ++x) { const size_t i = size_t(2 * y) * size_t(n) + size_t(2 * x); r[size_t(y) * size_t(m) + size_t(x)] = (h[i] + h[i + 1] + h[i + size_t(n)] + h[i + size_t(n) + 1]) / 4; }
    return r;
}
inline Alturas agrandar(const Alturas &h, int n) { // al doble
    const int m = n * 2; Alturas r(size_t(m) * size_t(m));
    const auto en = [&](int x, int y) { return h[size_t(std::clamp(y, 0, n - 1)) * size_t(n) + size_t(std::clamp(x, 0, n - 1))]; };
    for (int y = 0; y < m; ++y) for (int x = 0; x < m; ++x) { const int a = (x + 1) / 2 - 1, b = (y + 1) / 2 - 1; const float u = x & 1 ? .25F : .75F, v = y & 1 ? .25F : .75F; r[size_t(y) * size_t(m) + size_t(x)] = std::lerp(std::lerp(en(a, b), en(a + 1, b), u), std::lerp(en(a, b + 1), en(a + 1, b + 1), u), v); }
    return r;
}

// Hacia dónde corre el agua: "orden" va del mar a las cumbres, y cada punto baja a "destino", que siempre está antes.
struct Cuenca { std::vector<int> orden, destino; std::vector<float> largo; };
inline Cuenca llenar(Alturas &h, const Alturas &piso, int n, double celda) {
    const size_t N = h.size();
    Cuenca c; c.orden.reserve(N); c.destino.assign(N, -1); c.largo.assign(N, float(celda));
    std::vector<uint8_t> visto(N), hecho(N);
    using Punto = std::pair<float, int>; std::priority_queue<Punto, std::vector<Punto>, std::greater<>> cola; std::vector<int> pozo;
    for (int y = 0; y < n; ++y) for (int x = 0; x < n; ++x) if (const int i = y * n + x; !x || !y || x == n - 1 || y == n - 1 || piso[size_t(i)] <= 0) { visto[size_t(i)] = 1; cola.emplace(h[size_t(i)], i); }
    const std::array<std::pair<int, int>, 8> lados{{{1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}}};
    for (size_t visita = 0; visita < pozo.size() || !cola.empty();) {
        int i = 0; if (visita < pozo.size()) i = pozo[visita++]; else { i = cola.top().second; cola.pop(); }
        const int x = i % n, y = i / n; const float a = h[size_t(i)]; float mejor = 0; const bool fijo = piso[size_t(i)] <= 0 || !x || !y || x == n - 1 || y == n - 1;
        for (const auto &[dx, dy] : lados) {
            const int u = x + dx, v = y + dy; if (u < 0 || v < 0 || u >= n || v >= n) continue;
            const int j = v * n + u; const float d = float(celda) * (dx && dy ? 1.41421356F : 1.F);
            if (hecho[size_t(j)]) { // un poco al azar: si no, los ríos salen derechos como la cuadrícula
                const uint32_t z = (uint32_t(i) * 2654435761U) ^ (uint32_t(j) * 2246822519U); const float s = (a - h[size_t(j)]) / d * (.7F + .6F * float(z >> 16) / 65536.F);
                if (!fijo && s > mejor) { mejor = s; c.destino[size_t(i)] = j; c.largo[size_t(i)] = d; }
            } else if (!visto[size_t(j)]) {
                visto[size_t(j)] = 1; c.destino[size_t(j)] = i; c.largo[size_t(j)] = d;
                if (h[size_t(j)] <= a) { h[size_t(j)] = std::nextafter(a, 1e9F); pozo.push_back(j); } else cola.emplace(h[size_t(j)], j);
            }
        }
        hecho[size_t(i)] = 1; c.orden.push_back(i);
    }
    return c;
}

inline void llover(Alturas &h, const Alturas &piso, int n, double celda, int pasos, const Lluvia &l) {
    std::vector<float> agua(h.size());
    for (int k = 0; k < pasos; ++k) {
        for (size_t i = 0; i < h.size(); ++i) if (piso[i] > 0) h[i] = std::lerp(h[i], piso[i], float(l.levanta));
        const Cuenca c = llenar(h, piso, n, celda);
        std::ranges::fill(agua, float(celda * celda));
        for (size_t q = c.orden.size(); q-- > 0;) if (const int i = c.orden[q], j = c.destino[size_t(i)]; j >= 0) agua[size_t(j)] += agua[size_t(i)];
        for (const int o : c.orden) {
            const auto i = size_t(o); if (c.destino[i] < 0) continue;
            const float abajo = h[size_t(c.destino[i])], f = float(l.cava) * std::sqrt(agua[i]) / c.largo[i];
            h[i] = std::min((h[i] + f * abajo) / (1 + f), abajo + float(l.talud) * c.largo[i]);
        }
    }
}

// Empieza con el mapa chico, donde se hacen los valles grandes, y afina de a doble. n, potencia de dos.
inline Alturas gastar(const Alturas &piso, int n, double lado, const Lluvia &l = {}) {
    if (n <= 128) { Alturas h = piso; llover(h, piso, n, lado / n, 60, l); return h; }
    const Alturas medio = achicar(piso, n), abajo = agrandar(medio, n / 2);
    Alturas h = agrandar(gastar(medio, n / 2, lado, l), n / 2);
    for (size_t i = 0; i < h.size(); ++i) h[i] = piso[i] > 0 ? h[i] + piso[i] - abajo[i] : piso[i];
    llover(h, piso, n, lado / n, n <= 256 ? 30 : n <= 512 ? 14 : 6, l);
    return h;
}
}
