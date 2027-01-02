// SPDX-License-Identifier: GPL-3.0-only
// El dólar blue en la barra. Un clic cambia entre venta y compra.
#include "complemento.hpp"
#include <cmath>

using namespace complemento;
namespace {
std::string pesos(double n) { // 1500 -> $1.500
    std::string t = std::to_string(std::lround(n));
    for (int i = int(t.size()) - 3; i > 0; i -= 3) t.insert(size_t(i), ".");
    return "$" + t;
}
}

int main() {
    double compra = 0, venta = 0;
    bool veCompra = false;
    const auto mostrar = [&]() -> Muestra {
        if (venta <= 0) return {.icono = "money-symbolic", .texto = "—", .color = "tenue", .ayuda = "sin datos todavía"};
        return {.icono = "money-symbolic", .texto = pesos(veCompra ? compra : venta), .ayuda = "compra " + pesos(compra) + ", venta " + pesos(venta)};
    };
    return correr({.dato = [&](int, const std::string &t) {
                       if (const json j = json::parse(t, nullptr, false); j.is_object()) { compra = j.value("compra", compra); venta = j.value("venta", venta); }
                       return mostrar();
                   },
                   .clic = [&](const std::string &) { veCompra = !veCompra; return mostrar(); }});
}
