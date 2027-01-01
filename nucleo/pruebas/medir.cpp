// SPDX-License-Identifier: GPL-3.0-only
// Tiempo de una letra en el buscador: el comparador de KRunner y el nuestro, con las mismas aplicaciones.
#include "buscar/aplicaciones.hpp"
#include "original_krunner.hpp"
#include "base/texto.hpp"
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstdlib>
using namespace horyzon;
static std::u16string u16(const std::string &s) { return {s.begin(), s.end()}; }
template <class F> double mediana(F f) {
    std::vector<double> v;
    for (int i = 0; i < 400; ++i) { const auto a = std::chrono::steady_clock::now(); f(); v.push_back(std::chrono::duration<double, std::micro>(std::chrono::steady_clock::now() - a).count()); }
    std::ranges::sort(v);
    return v[v.size() / 2];
}
int main() {
    const Aplicaciones a(Aplicaciones::carpetasDelSistema(), "/nonexistent/uso", "es");
    std::vector<std::array<std::u16string, 3>> crudo; // ya preparados: se mide solo comparar
    for (const auto &x : a.todas()) crudo.push_back({u16(x.ficha.nombre.t), u16(x.ficha.generico.t), u16(x.ficha.claves.t)});
    printf("aplicaciones: %zu\n", a.todas().size());
    volatile double nada = 0;
    double tk = 0, tt = 0; int n = 0;
    for (const char *q : {"d", "di", "disc", "dicsord", "terminal", "roblox stu", "configuracion"}) {
        const std::u16string p = u16(q);
        const double k = mediana([&] {
            double s = 0;
            for (const auto &c : crudo) for (const auto &w : c) { if (const auto m = krunner::bitap(w, p, 1)) s += m->size + krunner::levenshtein(w, p); }
            nada = nada + s;
        });
        const double t = mediana([&] { nada = nada + double(a.buscar(q, 8).size()); });
        printf("%-14s KRunner %7.1f us   Horyzon %7.1f us   %4.1fx\n", q, k, t, k / t);
        tk += k; tt += t; ++n;
    }
    printf("promedio       KRunner %7.1f us   Horyzon %7.1f us   %4.1fx\n", tk / n, tt / n, tk / tt);
}
