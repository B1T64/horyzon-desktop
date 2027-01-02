// SPDX-License-Identifier: GPL-3.0-only
// Para escribir una pieza de la barra en C++. Lo que se dicen la pieza y Horyzon está en README.md, acá al lado.
#pragma once
#include <functional>
#include <iostream>
#include <nlohmann/json.hpp>
#include <optional>
#include <string>
#include <utility>
#include <vector>

namespace complemento {
using json = nlohmann::json;
struct Dibujo { std::string forma; std::vector<int> valores; }; // barras, linea, medidor o espectro; de 0 a 100
struct Muestra { std::string icono{}, texto{}, color = "texto", ayuda{}; std::optional<Dibujo> dibujo{}; };
struct Pieza {
    std::function<Muestra(int direccion, const std::string &texto)> dato{}; // llegó lo de una dirección de pieza.json
    std::function<Muestra(const std::string &cual)> clic{};                 // izquierdo, medio, arriba o abajo
    std::function<Muestra()> rato{};                                       // pasaron los cadaSegundos de pieza.json
    std::function<Muestra(const std::vector<int> &bandas)> sonido{};       // diez, de grave a agudo, de 0 a 100
};
inline void decir(const json &j) { std::cout << j.dump(-1, ' ', false, json::error_handler_t::replace) << std::endl; }
inline void decir(const Muestra &m) {
    json j{{"icono", m.icono}, {"texto", m.texto}, {"color", m.color}, {"ayuda", m.ayuda}};
    if (m.dibujo) j["dibujo"] = {{"forma", m.dibujo->forma}, {"valores", m.dibujo->valores}};
    decir(json{{"mostrar", j}});
}

// Lo que llega de internet puede ser cualquier cosa: si no se entiende, queda lo que se veía.
template <class F, class... A> void probar(const F &hacer, A &&...con) try { decir(hacer(std::forward<A>(con)...)); } catch (const std::exception &e) { std::cerr << e.what() << std::endl; decir(json{{"listo", true}}); }

// Atiende hasta que Horyzon la cierra. Entre un pedido y otro duerme: no gasta nada.
inline int correr(const Pieza &p) {
    for (std::string l; std::getline(std::cin, l);) {
        const json j = json::parse(l);
        if (j.contains("hola")) decir(json{{"hola", 1}});
        else if (const auto d = j.value("dato", ""); d == "rato" && p.rato) probar(p.rato);
        else if (d == "sonido" && p.sonido) probar(p.sonido, j.at("bandas").get<std::vector<int>>());
        else if (d == "internet" && p.dato) probar(p.dato, j.at("direccion").get<int>(), j.at("texto").get<std::string>());
        else if (j.contains("clic") && p.clic) probar(p.clic, j.at("clic").get<std::string>());
        else decir(json{{"listo", true}});
    }
    return 0;
}
}
