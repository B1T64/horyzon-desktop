// SPDX-License-Identifier: GPL-3.0-only
// Para escribir una pieza de la barra en C++. Lo que se dicen la pieza y Horyzon está en README.md, acá al lado.
#pragma once
#include <functional>
#include <iostream>
#include <nlohmann/json.hpp>
#include <string>
#include <utility>

namespace complemento {
using json = nlohmann::json;
struct Muestra { std::string icono, texto, color = "texto", ayuda; };
struct Pieza {
    std::function<Muestra(int direccion, const std::string &texto)> dato; // llegó lo de una dirección de pieza.json
    std::function<Muestra(const std::string &cual)> clic;                 // izquierdo, medio, arriba o abajo
};
inline void decir(const json &j) { std::cout << j.dump(-1, ' ', false, json::error_handler_t::replace) << std::endl; }
inline void decir(const Muestra &m) { decir({{"mostrar", {{"icono", m.icono}, {"texto", m.texto}, {"color", m.color}, {"ayuda", m.ayuda}}}}); }

// Lo que llega de internet puede ser cualquier cosa: si no se entiende, queda lo que se veía.
template <class F, class... A> void probar(const F &hacer, A &&...con) try { decir(hacer(std::forward<A>(con)...)); } catch (const std::exception &e) { std::cerr << e.what() << std::endl; decir(json{{"listo", true}}); }

// Atiende hasta que Horyzon la cierra. Entre un pedido y otro duerme: no gasta nada.
inline int correr(const Pieza &p) {
    for (std::string l; std::getline(std::cin, l);) {
        const json j = json::parse(l);
        if (j.contains("hola")) decir(json{{"hola", 1}});
        else if (j.contains("dato") && p.dato) probar(p.dato, j.at("direccion").get<int>(), j.at("texto").get<std::string>());
        else if (j.contains("clic") && p.clic) probar(p.clic, j.at("clic").get<std::string>());
        else decir(json{{"listo", true}});
    }
    return 0;
}
}
