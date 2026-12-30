// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <nlohmann/json.hpp>
#include <string>

namespace tero {
// Procesador, memoria y temperaturas. Una muestra cuesta tres lecturas de archivo; nadie la pide con un juego en pantalla.
class Sistema {
public:
    Sistema();
    ~Sistema();
    nlohmann::json medir();
private:
    std::string sensor_;
    unsigned long long total_ = 0, libre_ = 0;
    void *nvml_ = nullptr, *placa_ = nullptr;
    int (*temperatura_)(void *, int, unsigned *) = nullptr;
    int (*uso_)(void *, void *) = nullptr;
};
}
