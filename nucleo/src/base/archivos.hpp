// SPDX-License-Identifier: GPL-3.0-only
// Leer y guardar archivos enteros.
#pragma once
#include <filesystem>
#include <optional>
#include <string>

namespace horyzon {
std::optional<std::string> leerArchivo(const std::filesystem::path &ruta); // nada si no está o no se puede leer
bool guardarArchivo(const std::filesystem::path &ruta, const std::string &texto); // entero o nada
}
