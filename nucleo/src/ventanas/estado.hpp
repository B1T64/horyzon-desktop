// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <functional>
#include <map>
#include <nlohmann/json.hpp>
#include <optional>
#include <string>

namespace horyzon {
using json = nlohmann::json;
using Id = std::uint64_t;

struct Punto { double x = 0, y = 0; bool operator==(const Punto &) const = default; };
struct Camara { double x = 0, y = 0, zoom = 1; }; // en un plano: la esquina de lo que se ve, y cuánto se agranda

struct Ventana {
    Id id = 0, escritorio = 0;
    std::string app, titulo;
    bool foco = false, flotante = false, urgente = false;
    bool contesta = true; // false: se le pidió cerrarse y no contesta el saludo de niri
    int columna = 0, fila = 0, proceso = 0;
    double x = 0, y = 0, ancho = 0, alto = 0; // x,y solo en flotantes
    std::optional<Punto> lugar{}; // en el plano, si su grupo no tiene bordes: no cambia al mover la vista
};
struct Escritorio {
    Id id = 0;
    int indice = 0;
    std::string nombre{}, salida{};
    bool activo = false, foco = false, urgente = false;
    std::optional<Id> ventana{};
    std::optional<Camara> lienzo{}; // si no tiene bordes: qué parte del plano se ve (lienzo.hpp)
};

// Lo que pasa en el motor de ventanas, traducido a algo propio. Para otro motor se cambia solo leer() y las órdenes.
class Estado {
public:
    static constexpr std::string_view cajon = "cajon"; // escritorio donde se guardan las ventanas escondidas
    bool leer(const json &evento); // true si cambió algo que se ve
    json resumen() const;
    bool escondida(const Ventana &v) const;
    const Escritorio *enfocado() const;
    const Escritorio *porNombre(std::string_view n) const;
    const Ventana *ventanaEnfocada() const;
    bool cubre(const Ventana &v) const; // ocupa toda la pantalla, sin barra ni márgenes
    bool pantallaCompleta() const; // la ventana enfocada ocupa toda la pantalla
    bool tapaDock(const Escritorio &e) const; // alguna ventana de ese espacio pisa el lugar del dock
    // NOLINTBEGIN(readability-magic-numbers): valen hasta que la interfaz y el motor de ventanas dicen los de verdad
    double altoDock = 76, anchoDock = 700;
    double anchoPantalla = 1920, altoPantalla = 1080; // la del foco
    // NOLINTEND(readability-magic-numbers)
    bool vista = false;
    bool lienzos = false; // este niri sabe de grupos sin bordes
    std::map<Id, bool> capturas; // programas que están viendo la pantalla ahora
    std::map<Id, Ventana> ventanas;
    std::map<Id, Escritorio> escritorios;
};

namespace ordenes { // acciones de niri en JSON
json accion(std::string_view nombre, json datos = json::object());
json enfocar(Id v);
json cerrar(Id v);
json mover(Id v, Id escritorio, bool seguir);
json posicion(Id v, double x, double y);
json lugares(Id escritorio, const std::map<Id, Punto> &ventanas); // en un plano, todas en el mismo cuadro
json vista(Id escritorio, Camara c, bool suave);
json tamano(Id v, double ancho, double alto);
json lanzar(const std::vector<std::string> &c);
}
}
