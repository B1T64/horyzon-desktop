// SPDX-License-Identifier: GPL-3.0-only
// "Llevarme mi escritorio": lo que la persona acomodó, en un solo archivo, para abrirlo en otra PC o después de reinstalar.
// Tiene dos partes: "diseno", cómo se ve, y "tuyo", lo que escribió ella, que va solo si lo pide.
// El archivo puede venir de otro. Una tabla dice qué entra y con qué forma; lo que no está en ella no pasa: ni comandos,
// ni carpetas, ni la dirección donde se busca, ni cuándo se bloquea la pantalla.
#pragma once
#include "base/unidades.hpp"
#include <expected>
#include <nlohmann/json.hpp>
#include <string>

namespace horyzon::mudanza {
using nlohmann::json;
constexpr std::size_t tope = 2 * mebi; // un escritorio lleno ocupa 10 KB; lo demás es aire para las notas

// opciones: las clases de pieza que hay y qué se elige en cada una, { "agua": ["vasos", "color"], "hora": [] }. Lo demás que guarde una pieza lo escribió la persona.
json armar(const json &ajustes, const json &opciones, const std::string &notas, bool tuyo);
std::expected<json, std::string> entender(const std::string &texto, const json &opciones); // ya sin lo que no pasa
// Los ajustes propios con el paquete puesto. Lo escrito en las piezas de esta PC queda, salvo que se traiga lo del paquete.
json poner(json propios, const json &fabrica, const json &paquete, const json &opciones, bool tuyo);
json resumen(const json &paquete); // para contarle a la persona qué trae antes de tocar nada
}
