// SPDX-License-Identifier: GPL-3.0-only
// Cuánto trabajó el procesador en el último minuto, en una línea.
#include "complemento.hpp"
#include <deque>
#include <fstream>

using namespace complemento;
namespace {
constexpr size_t puntos = 30;
struct Cuenta { double total = 0, quieto = 0; };
Cuenta leer() { // el primer renglón de /proc/stat: "cpu" y el tiempo que se fue en cada cosa; el cuarto y el quinto son sin hacer nada
    std::ifstream f("/proc/stat");
    std::string cpu;
    Cuenta c;
    f >> cpu;
    double x = 0;
    for (int i = 0; i < 8 && f >> x; ++i) { c.total += x; if (i == 3 || i == 4) c.quieto += x; }
    return c;
}
}

int main() {
    std::deque<int> linea(puntos, 0);
    Cuenta antes = leer();
    return correr({.rato = [&]() -> Muestra {
        const Cuenta ahora = leer();
        const double paso = ahora.total - antes.total;
        linea.pop_front();
        linea.push_back(paso > 0 ? int(100 * (1 - (ahora.quieto - antes.quieto) / paso)) : linea.back());
        antes = ahora;
        return {.color = "segundo", .ayuda = std::to_string(linea.back()) + "%", .dibujo = Dibujo{"linea", {linea.begin(), linea.end()}}};
    }});
}
