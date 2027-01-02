// SPDX-License-Identifier: GPL-3.0-only
// Lo que niri, que está en Rust, llama de acá. El otro lado es motor/niri/src/layout/dwindle/mod.rs: si cambia uno, cambia el otro.
#include "reparto/arbol.hpp"
#include <algorithm>
#include <memory>

using horyzon::reparto::Arbol;
using horyzon::reparto::Lado;
using horyzon::reparto::Lugar;

extern "C" {
Arbol *horyzon_arbol_copia(const Arbol *de) noexcept { return (de ? std::make_unique<Arbol>(*de) : std::make_unique<Arbol>()).release(); }
void horyzon_arbol_borrar(Arbol *a) noexcept { delete a; }
void horyzon_arbol_poner(Arbol *a, const int *eran, size_t hay, bool cuadros, const Lugar *pantalla, double hueco) noexcept {
    a->poner({eran, hay}, cuadros, *pantalla, hueco);
}
// Escribe hasta "entran" lugares, y dice cuántos hay. conUnaMas: los que habría con otra ventana, solo en cuadros.
size_t horyzon_arbol_lugares(const Arbol *a, bool conUnaMas, const Lugar *pantalla, double hueco, Lugar *salen, size_t entran) noexcept {
    const auto l = conUnaMas ? a->conUnaMas(*pantalla, hueco) : a->lugares(*pantalla, hueco);
    std::ranges::copy_n(l.begin(), std::ptrdiff_t(std::min(entran, l.size())), salen);
    return l.size();
}
Lugar horyzon_arbol_despues(const Arbol *a, int cual, const Lugar *pantalla, double hueco) noexcept { return a->despuesDe(cual, *pantalla, hueco); }
bool horyzon_arbol_arrastrar(Arbol *a, int cual, Lado lado, double cuanto, const Lugar *pantalla, double hueco) noexcept {
    return a->arrastrar(cual, lado, cuanto, *pantalla, hueco);
}
void horyzon_arbol_emparejar(Arbol *a) noexcept { a->emparejar(); }
// Los lugares de ancho 0 son ventanas que no están repartidas. Devuelve -1 si de ese lado no hay ninguna.
int horyzon_vecino(const Lugar *lugares, size_t hay, int desde, Lado lado) noexcept {
    std::vector<std::optional<Lugar>> l(hay);
    for (size_t i = 0; i < hay; ++i) if (lugares[i].ancho > 0) l[i] = lugares[i];
    return horyzon::reparto::vecino(l, desde, lado).value_or(horyzon::reparto::nueva);
}
}
