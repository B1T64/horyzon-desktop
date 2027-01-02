// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <string>
#include <string_view>
#include <vector>

namespace horyzon {
// Un programa de afuera, con su entrada y su salida en caños y nada más del motor. Soltarlo lo cierra.
class Proceso {
public:
    explicit Proceso(const std::vector<std::string> &orden);
    ~Proceso();
    Proceso(const Proceso &) = delete;
    Proceso &operator=(const Proceso &) = delete;
    int salida() const { return salida_; } // -1: no arrancó. No traba al leer
    bool decir(std::string_view t) const;  // false: no lo está leyendo
private:
    int quien_ = -1, entrada_ = -1, salida_ = -1; // quien_ es un pidfd: su número de proceso pudo haber pasado a otro programa
};
}
