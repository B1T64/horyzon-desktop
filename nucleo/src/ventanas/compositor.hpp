// SPDX-License-Identifier: GPL-3.0-only
// Motor de ventanas. Todo el escritorio habla en el idioma de niri (niri-ipc); otro motor se suma traduciendo ida y vuelta.
#pragma once
#include "base/enchufe.hpp"
#include "ventanas/estado.hpp"
#include <memory>

namespace horyzon {
class Compositor {
public:
    using AlLlegar = std::function<void(const json &)>;
    virtual ~Compositor() = default;
    virtual const char *nombre() const = 0;
    virtual int fd() const = 0;
    virtual void empezar(const AlLlegar &) {}
    virtual bool atender(const AlLlegar &f) = 0; // false = se cerró
    virtual json ordenar(const json &o) = 0;
    static std::unique_ptr<Compositor> elegir(); // según la sesión; nullptr si no hay ninguno conocido
};

namespace hyprland { // traducción pura, sin sockets, para poder probarla
inline constexpr Id idCajon = 1ull << 40;
std::vector<json> eventos(const json &ventanas, const json &escritorios, const json &monitores, const json &activa);
struct Traductor {
    std::map<Id, int> ancho; // Hyprland pide ancho y alto juntos
    double x = 0, y = 0;     // esquina útil de la pantalla enfocada
    std::vector<std::string> ordenes(const json &accion);
};
}
}
