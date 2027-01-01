// SPDX-License-Identifier: GPL-3.0-only
// El motor del escritorio: junta las partes y habla con la interfaz. Lo que se le puede pedir está en pedidos.cpp.
#pragma once
#include "ventanas/acompanar.hpp"
#include "ajustes.hpp"
#include "buscar/aplicaciones.hpp"
#include "buscar/archivos.hpp"
#include "ventanas/cajon.hpp"
#include "ventanas/compositor.hpp"
#include "equipo/copiado.hpp"
#include "ventanas/grupos.hpp"
#include "equipo/luz.hpp"
#include "ventanas/miniaturas.hpp"
#include "equipo/sistema.hpp"
#include "equipo/sonido.hpp"
#include <chrono>

namespace horyzon {
namespace fs = std::filesystem;
std::string rutaPropia(); // por dónde se le habla al que ya está corriendo

class Motor {
public:
    Motor(json fabrica, std::unique_ptr<Compositor> ventanas);
    ~Motor();

    int correr();
    void pedido(std::string_view l); // una orden de la interfaz o de "horyzon <orden>"
    void evento(const json &e);      // algo que contó el motor de ventanas
    void avisar();                   // manda lo que haya cambiado

private:
    void decir(const json &j);
    json ordenar(const json &o);
    void decirAjustes();
    void aplicarAjustes();
    void pantalla();
    static json curvas();

    bool esJuego(const Ventana &v) const;
    bool juego() const;
    std::string tipo(const Ventana &v) const;

    // La interfaz necesita un archivo para dibujarla. Va en la carpeta de la sesión: está en memoria, no en el disco.
    std::string verImagen(const Copia &c) const;

    json ficha(const Aplicacion &a) const;
    void lanzar(const Aplicacion &a);

    void masResultados(const std::string &t, json &r);

    fs::path config_, copias_;
    bool cerrada_ = false;
    using Reloj = std::chrono::steady_clock;
    std::optional<Reloj::time_point> latido_; // la última vez que la interfaz dijo que sigue viva
    Reloj::time_point buscado_{};
    Ajustes ajustes_;
    std::unique_ptr<Compositor> ventanas_;
    json ultimo_;
    std::string busqueda_;
    bool conocidas_ = false, buscando_ = false;
    std::unique_ptr<Luz> luz_;
    Archivos archivos_;
    Estado estado_;
    Aplicaciones apps_;
    Cajon cajon_;
    Pegadas pegadas_;
    Cuadros cuadros_;
    Grupos grupos_;
    bool achicar_ = false; // que las ventanas se achiquen para entrar todas
    std::vector<std::string> cerradas_; // programas que cerraste, el último al final
    Reabrir reabrir_;
    std::unique_ptr<Oido> oido_;
    std::unique_ptr<Retratista> retratista_;
    bool cambio_ = false, cambioCopiado_ = false;
    Copiado copiado_;
    std::unique_ptr<Sistema> sistema_;
};
}
