// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <array>
#include <cstdint>
#include <span>
#include <sys/types.h>
#include <vector>

namespace horyzon {
// De muestras de sonido a diez rayas (graves a agudos, de 0 a 1). Sin relojes ni archivos, para poder probarlo.
class Rayas {
public:
    static constexpr int cuantas = 10, ritmo = 24000, ventana = 2048, porSegundo = 30, paso = ritmo / porSegundo;
    static constexpr int alturas = 24; // más no se distingue
    using Valores = std::array<float, cuantas>;
    Rayas();
    const Valores &sumar(std::span<const float> muestras); // un paso: "paso" muestras, "porSegundo" veces
private:
    std::vector<float> cola_, forma_;
    std::array<int, cuantas + 1> cortes_{};
    Valores v_{};
    float techo_ = 0;
};

// Lo que sale por los parlantes. pw-record corre solo mientras hay algo que mostrar.
class Oido {
public:
    Oido();
    ~Oido();
    Oido(const Oido &) = delete;
    Oido &operator=(const Oido &) = delete;
    int fd() const { return fd_; }
    bool leer(std::array<int, Rayas::cuantas> &r, bool &cambio); // false = se cortó
private:
    int fd_ = -1;
    pid_t pid_ = -1;
    size_t hay_ = 0;
    std::array<float, Rayas::paso> bloque_{};
    std::array<int, Rayas::cuantas> ultimo_{};
    Rayas rayas_;
};
}
