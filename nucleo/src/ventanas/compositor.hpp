// SPDX-License-Identifier: GPL-3.0-only
// Motor de ventanas. Todo el escritorio habla en el idioma de niri (niri-ipc); otro motor se suma traduciendo ida y vuelta.
#pragma once
#include "base/enchufe.hpp"
#include "ventanas/estado.hpp"
#include <memory>

namespace horyzon {
constexpr int esperaRespuesta = 5'000; // ms: lo que se espera a que conteste antes de abrir la charla de nuevo
class Compositor {
public:
    using AlLlegar = std::function<void(const json &)>;
    virtual ~Compositor() = default;
    virtual const char *nombre() const = 0;
    virtual int fd() const = 0;
    virtual void empezar(const AlLlegar &) {}
    virtual bool atender(const AlLlegar &f) = 0; // false = se cerró
    virtual json ordenar(const json &o) = 0;
    virtual bool juntas(const json &) { return false; } // varias órdenes en un solo cuadro; false = no sabe, y no hizo ninguna
    virtual bool acomodar(const std::string &, Id) { return false; } // true = lo hace él; si no, lo arma Grupos con órdenes de niri
    static std::unique_ptr<Compositor> elegir(int espera = esperaRespuesta); // según la sesión; nullptr si no hay ninguno conocido
};

namespace hyprland {
std::unique_ptr<Compositor> conectado(const std::string &carpeta); // nullptr si no contesta

// Traducción pura, sin sockets, para poder probarla.
inline constexpr Id idCajon = 1ull << 40;
std::string dir(Id ventana); // cómo la nombra Hyprland en sus órdenes
inline constexpr int hexadecimal = 16; // en qué base escribe esas direcciones
std::vector<json> eventos(const json &ventanas, const json &escritorios, const json &monitores, const json &activa);
struct Traductor {
    std::map<Id, int> ancho; // Hyprland pide ancho y alto juntos
    double x = 0, y = 0;     // esquina útil de la pantalla enfocada
    std::vector<std::string> ordenes(const json &accion);
};
// Las órdenes que dejan a estas ventanas, en este orden, en la forma pedida. Terminan con el foco en la misma.
struct Reparto {
    std::vector<Id> ventanas;
    std::string forma;
    std::vector<double> partes; // cuánto ocupa cada columna, de 0 a 1; vacío: lo de siempre en esa forma
    Id foco = 0, junta = 0;     // junta: una cualquiera de las que están en pestañas
    std::vector<std::string> ordenes() const;
};
std::vector<double> partes(const std::string &forma, int ventanas);
}
}
