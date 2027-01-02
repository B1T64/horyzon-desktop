// SPDX-License-Identifier: GPL-3.0-only
// Miles de años de lluvia sobre un mapa de alturas: cada punto manda su agua a la bajada más empinada, y los ríos cavan más cuanta más agua juntan.
// La cuenta es la de los geólogos ("stream power"), resuelta de abajo hacia arriba como Braun y Willett (2013): con pasos largos no explota.
// Los pozos se llenan desde los bordes, como en Barnes (2014): así toda el agua llega al mar, y quedan valles de fondo plano.
#pragma once
#include <algorithm>
#include <array>
#include <bit>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <functional>
#include <vector>

namespace erosion {
using Alturas = std::vector<float>; // n x n, en km

struct Lluvia { double cava = .08, levanta = .20, talud = 1.6; }; // cuánto cava el agua; cuánto vuelve a subir la montaña en cada paso; lo más empinado que aguanta la piedra

constexpr int Chico = 128, Mediano = 256, Grande = 512;                         // lados del mapa
constexpr int PasosChico = 60, PasosMediano = 30, PasosGrande = 12, PasosMayor = 4; // los valles salen en el mapa chico, que es barato; en los grandes solo se afinan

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

// Los puntos que esperan, del más bajo al más alto. Los que salen nunca bajan de altura: alcanza con repartirlos en estantes por altura y ordenar solo el estante que toca.
struct Punto { float h; int sigue; }; // la altura, y el que le sigue en su estante: juntos, que se leen a la vez
class Espera {
    static uint64_t clave(float h, int i) { const auto b = std::bit_cast<uint32_t>(h + 0.F); return uint64_t(b >> 31 ? ~b : b | 0x80000000U) << 32 | uint32_t(i); } // ordena por altura y, si empatan, por punto
    std::vector<int> primero_;
    std::vector<uint64_t> toca_; // el estante abierto
    float desde_ = 0, escala_ = 0; int cual_ = -1;
  public:
    explicit Espera(size_t puntos) : primero_(std::max<size_t>(1, puntos / 2)) {}
    void empezar(float a, float b) { desde_ = a; escala_ = b > a ? float(primero_.size()) / (b - a) : 0; cual_ = -1; std::ranges::fill(primero_, -1); }
    void entra(Punto &p, int i) {
        const int e = std::clamp(int((p.h - desde_) * escala_), 0, int(primero_.size()) - 1);
        if (e <= cual_) { toca_.push_back(clave(p.h, i)); std::ranges::push_heap(toca_, std::greater{}); return; }
        p.sigue = primero_[size_t(e)]; primero_[size_t(e)] = i;
    }
    int sale(const std::vector<Punto> &p) { // el más bajo, o -1 si no queda ninguno
        while (toca_.empty()) {
            if (++cual_ >= int(primero_.size())) return -1;
            for (int i = primero_[size_t(cual_)]; i >= 0; i = p[size_t(i)].sigue) toca_.push_back(clave(p[size_t(i)].h, i));
            std::ranges::make_heap(toca_, std::greater{});
        }
        std::ranges::pop_heap(toca_, std::greater{}); const int i = int(uint32_t(toca_.back())); toca_.pop_back(); return i;
    }
};

// Hacia dónde corre el agua: «orden» va del mar a las cumbres, y cada punto baja a su «destino», que siempre está antes.
class Cuenca {
    enum : uint8_t { Lado = 7, Visto = 8, Hecho = 16, Borde = 32, Fijo = 64, Pozo = 128 }; // Lado: a cuál de los ocho vecinos baja. Fijo: el mar y los bordes, adonde llega el agua
    static constexpr std::array<int, 8> dx{1, -1, 0, 0, 1, 1, -1, -1}, dy{0, 0, 1, -1, 1, -1, 1, -1};
    const int n_; const float celda_;
    std::array<int, 8> lados_{}; std::array<float, 8> lejos_{};
    std::vector<uint8_t> nace_, estado_; std::vector<int> pozo_, orillas_; std::vector<Punto> p_; std::vector<float> mejor_; std::vector<int> cual_; std::vector<uint32_t> uno_, otro_;
    Espera cola_;

    static constexpr uint32_t Uno = 2654435761U, Otro = 2246822519U;           // impares grandes: desparraman bien los bits
    static constexpr float AzarMin = .7F, AzarVaria = .6F, Diagonal = 1.41421356F; // la pendiente se multiplica por algo entre .7 y 1,3
    static float azar(uint32_t uno, uint32_t otro) { return AzarMin + AzarVaria * float(int((uno ^ otro) >> 16)) / 65536.F; } // sin un poco de azar, los ríos salen derechos como la cuadrícula
    bool adentro(int i, size_t k) const { const int u = i % n_ + dx[k], v = i / n_ + dy[k]; return u >= 0 && v >= 0 && u < n_ && v < n_; } // ¿tiene vecino de ese lado?
    bool tocaTierra(int i) const { for (size_t k = 0; k < 8; ++k) if (adentro(i, k) && !(nace_[size_t(i + lados_[k])] & Fijo)) return true; return false; }
    void baja(size_t i, size_t lado) { estado_[i] = uint8_t((estado_[i] & ~Lado) | lado); }

    // Desde el mar hacia arriba. Cada punto baja al que lo encontró; en un pozo, que se llena hasta que rebalsa, al más empinado de los que ya tienen salida.
    void inundar(Alturas &h) {
        const auto [a0, b0] = std::ranges::minmax(h); estado_ = nace_; orden.clear(); pozo_.clear(); cola_.empezar(a0, b0);
        for (size_t i = 0; i < h.size(); ++i) p_[i].h = h[i];
        for (const int i : orillas_) cola_.entra(p_[size_t(i)], i);
        for (size_t visita = 0;;) {
            int i = 0; if (visita < pozo_.size()) i = pozo_[visita++]; else if (i = cola_.sale(p_); i < 0) break;
            const float a = p_[size_t(i)].h; const uint8_t soy = estado_[size_t(i)]; float mejor = 0;
            for (size_t k = 0; k < 8; ++k) {
                if ((soy & Borde) && !adentro(i, k)) continue;
                const int j = i + lados_[k]; const auto q = size_t(j);
                if (estado_[q] & Visto) {
                    if ((soy & Pozo) && (estado_[q] & Hecho)) if (const float s = (a - p_[q].h) / lejos_[k] * azar(uint32_t(i) * Uno, uint32_t(j) * Otro); s > mejor) { mejor = s; baja(size_t(i), k); }
                    continue;
                }
                estado_[q] = uint8_t(estado_[q] | Visto | (k ^ (k < 4 ? 1U : 3U))); // de vuelta: el lado de enfrente
                if (p_[q].h <= a) { h[q] = p_[q].h = std::nextafter(a, 1e9F); estado_[q] |= Pozo; pozo_.push_back(j); } else cola_.entra(p_[q], j);
            }
            estado_[size_t(i)] |= Hecho; orden.push_back(i);
        }
    }
    // El resto, al vecino más empinado. Va fila por fila, sin saltos, para que el procesador haga varios puntos a la vez.
    void bajar(const Alturas &h) {
        const auto n = size_t(n_);
        for (size_t y = 1; y + 1 < n; ++y) {
            std::ranges::fill(mejor_, 0.F); std::ranges::fill(cual_, -1);
            for (size_t x = 0; x < n; ++x) { uno_[x] = uint32_t(y * n + x) * Uno; otro_[x] = uint32_t(y * n + x) * Otro; }
            for (size_t k = 0; k < 8; ++k) {
                const float *const a = &h[y * n], *const b = a + lados_[k], d = lejos_[k]; float *const m = mejor_.data(); int *const c = cual_.data(); const uint32_t *const u = uno_.data(), *const v = otro_.data(), w = uint32_t(lados_[k]) * Otro;
                for (size_t x = 1; x < n - 1; ++x) { const float s = (a[x] - b[x]) / d * azar(u[x], v[x] + w), va = m[x]; c[x] = s > va ? int(k) : c[x]; m[x] = s > va ? s : va; }
            }
            for (size_t x = 1; x + 1 < n; ++x) if (cual_[x] >= 0 && !(estado_[y * n + x] & (Fijo | Pozo))) baja(y * n + x, size_t(cual_[x]));
        }
    }

  public:
    std::vector<int> orden;
    Cuenca(const Alturas &piso, int n, double celda) : n_(n), celda_(float(celda)), nace_(piso.size()), p_(piso.size()), mejor_(size_t(n)), cual_(size_t(n)), uno_(size_t(n)), otro_(size_t(n)), cola_(piso.size()) {
        for (size_t k = 0; k < 8; ++k) { lados_[k] = dy[k] * n + dx[k]; lejos_[k] = celda_ * (k < 4 ? 1.F : Diagonal); }
        for (int y = 0; y < n; ++y) for (int x = 0; x < n; ++x) { const auto i = size_t(y * n + x); const bool borde = !x || !y || x == n - 1 || y == n - 1; nace_[i] = uint8_t((borde ? Borde : 0) | (borde || piso[i] <= 0 ? Fijo | Visto : 0)); }
        for (int i = 0; i < n * n; ++i) if ((nace_[size_t(i)] & Fijo) && tocaTierra(i)) orillas_.push_back(i); // mar adentro no pasa nada: se empieza por los que tocan tierra
        orden.reserve(piso.size());
    }
    void llenar(Alturas &h) { inundar(h); bajar(h); }
    int destino(size_t i) const { return estado_[i] & Fijo ? -1 : int(i) + lados_[estado_[i] & Lado]; } // -1: ya llegó
    float largo(size_t i) const { return estado_[i] & Fijo ? celda_ : lejos_[estado_[i] & Lado]; }
};

inline void llover(Alturas &h, const Alturas &piso, int n, double celda, int pasos, const Lluvia &l) {
    Cuenca c(piso, n, celda); std::vector<float> agua(h.size());
    for (int k = 0; k < pasos; ++k) {
        for (size_t i = 0; i < h.size(); ++i) if (piso[i] > 0) h[i] = std::lerp(h[i], piso[i], float(l.levanta));
        c.llenar(h);
        std::ranges::fill(agua, float(celda * celda));
        for (size_t q = c.orden.size(); q-- > 0;) if (const int i = c.orden[q], j = c.destino(size_t(i)); j >= 0) agua[size_t(j)] += agua[size_t(i)];
        for (size_t i = 0; i < h.size(); ++i) agua[i] = float(l.cava) * std::sqrt(agua[i]) / c.largo(i); // de acá en más, cuánto cava
        for (const int o : c.orden) {
            const auto i = size_t(o); const int j = c.destino(i); if (j < 0) continue;
            const float abajo = h[size_t(j)], f = agua[i];
            h[i] = std::min((h[i] + f * abajo) / (1 + f), abajo + float(l.talud) * c.largo(i));
        }
    }
}

// Empieza con el mapa chico, donde se hacen los valles grandes, y afina de a doble. n, potencia de dos.
inline Alturas gastar(const Alturas &piso, int n, double lado, const Lluvia &l = {}) {
    if (n <= Chico) { Alturas h = piso; llover(h, piso, n, lado / n, PasosChico, l); return h; }
    const Alturas medio = achicar(piso, n), abajo = agrandar(medio, n / 2);
    Alturas h = agrandar(gastar(medio, n / 2, lado, l), n / 2);
    for (size_t i = 0; i < h.size(); ++i) h[i] = piso[i] > 0 ? h[i] + piso[i] - abajo[i] : piso[i];
    llover(h, piso, n, lado / n, n <= Mediano ? PasosMediano : n <= Grande ? PasosGrande : PasosMayor, l);
    return h;
}
}
