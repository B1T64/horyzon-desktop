// SPDX-License-Identifier: GPL-3.0-only
// Para escribir una pieza de la barra en C++. Lo que se dicen la pieza y Horyzon está en README.md, acá al lado.
#pragma once
#include <functional>
#include <iostream>
#include <nlohmann/json.hpp>
#include <string>

namespace complemento {
using json = nlohmann::json;
struct Muestra { std::string icono, texto, color = "texto", ayuda; };
struct Pieza {
    std::function<Muestra(int direccion, const std::string &texto)> dato; // llegó lo de una dirección de pieza.json
    std::function<Muestra(const std::string &cual)> clic;                 // izquierdo, medio, arriba o abajo
};
inline void decir(const json &j) { std::cout << j.dump(-1, ' ', false, json::error_handler_t::replace) << std::endl; }
inline void decir(const Muestra &m) { decir({{"mostrar", {{"icono", m.icono}, {"texto", m.texto}, {"color", m.color}, {"ayuda", m.ayuda}}}}); }

// Atiende hasta que Horyzon la cierra. Entre un pedido y otro duerme: no gasta nada.
inline int correr(const Pieza &p) {
    for (std::string l; std::getline(std::cin, l);) {
        const json j = json::parse(l);
        if (j.contains("hola")) decir(json{{"hola", 1}});
        else if (j.contains("dato") && p.dato) decir(p.dato(j.at("direccion"), j.at("texto")));
        else if (j.contains("clic") && p.clic) decir(p.clic(j.at("clic")));
        else decir(json{{"listo", true}});
    }
    return 0;
}
}
