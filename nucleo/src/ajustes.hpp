// SPDX-License-Identifier: GPL-3.0-only
// Ajustes: los de fábrica (datos/ajustes.json) y encima los del usuario (~/.config/horyzon/ajustes.json). Solo se escriben los segundos.
#pragma once
#include <filesystem>
#include <nlohmann/json.hpp>

namespace horyzon {
class Ajustes {
public:
    Ajustes(nlohmann::json fabrica, std::filesystem::path propio);
    const nlohmann::json &todos() const { return todos_; }
    const std::string &mal() const { return mal_; } // qué pasó con los propios al abrirlos; vacío si anduvieron
    bool cambiar(const nlohmann::json &parche); // null = volver a lo de fábrica; false si no se pudo guardar
    const nlohmann::json &propios() const { return propios_; }
    const nlohmann::json &fabrica() const { return fabrica_; }
    bool reemplazar(nlohmann::json propios); // todos los propios de una vez
    // Lo que tiene que saber niri (color del borde, efecto al abrir y cerrar, pantallas). Solo escribe si cambió.
    bool escribirNiri(const std::filesystem::path &destino, const std::filesystem::path &efectos) const;
    bool escribirEntrada(const std::filesystem::path &destino) const; // mouse y teclado: va después de pc.kdl, porque de eso niri usa lo último que lee
private:
    void leerPropios();
    void juntar();
    nlohmann::json fabrica_, propios_ = nlohmann::json::object(), todos_;
    std::filesystem::path ruta_;
    std::string mal_;
    bool intocable_ = false;
};
}
