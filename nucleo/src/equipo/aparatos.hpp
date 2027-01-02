// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <chrono>
#include <filesystem>
#include <functional>
#include <nlohmann/json.hpp>
#include <optional>
#include <string>

namespace horyzon {
// Los monitores prendidos para mostrar en Ajustes: lo que aceptan y lo que tienen puesto. "salidas" es lo que contesta niri a Outputs.
nlohmann::json pantallas(const nlohmann::json &salidas);
// Lo guardado en los ajustes, escrito para niri. Lo que no tenga la forma justa se saltea: nada de texto libre en su configuración.
std::string pantallasNiri(const nlohmann::json &guardadas);

// Cambiar un monitor sin quedarse a oscuras: se prueba sin guardar y, si nadie dice que se ve bien, vuelve solo.
class PruebaPantalla {
public:
    using Reloj = std::chrono::steady_clock;
    using Ordenar = std::function<nlohmann::json(const nlohmann::json &)>;
    static constexpr std::chrono::seconds plazo{15};
    // En "nota" queda cómo volver mientras dura la prueba: si el motor se cae en el medio, el que arranca después vuelve.
    PruebaPantalla(std::filesystem::path nota, Ordenar ordenar) : nota_(std::move(nota)), ordenar_(std::move(ordenar)) {}
    bool empezar(const nlohmann::json &pedido, Reloj::time_point ahora); // {id, ancho, alto, mhz, escala}; false = no se puede, y queda como estaba
    std::optional<Reloj::time_point> pendiente() const { return hasta_; }
    bool tic(Reloj::time_point ahora) { return hasta_ && ahora >= *hasta_ && volver(); } // true = se acabó el tiempo y volvió
    nlohmann::json dejar(); // lo que hay que guardar en los ajustes; null si no había nada a prueba
    bool volver();          // false = no había nada a prueba
private:
    bool mandar(const nlohmann::json &ordenes) const;
    std::filesystem::path nota_;
    Ordenar ordenar_;
    std::optional<Reloj::time_point> hasta_;
    nlohmann::json antes_, elegido_;
};
}
