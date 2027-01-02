// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <filesystem>
#include <nlohmann/json.hpp>
#include <string>

namespace horyzon {
// Lo elegido en Ajustes para el mouse, el panel táctil y el teclado, escrito para niri. Lo que no tenga la forma justa se saltea: nada de texto libre en su configuración.
// niri no mezcla: una sección "mouse", "touchpad" o "xkb" reemplaza entera a la de pc.kdl. Por eso, sin nada elegido no se escribe ninguna.
std::string entradaNiri(const nlohmann::json &mouse, const nlohmann::json &teclado, const nlohmann::json &tactil = nullptr);
bool hayTactil(const std::filesystem::path &aparatos); // las notebooks (/run/udev/data): ahí se muestra esa parte de Ajustes

// Los teclados del sistema que tienen todas esas palabras, con su nombre traducido: [{idioma, variante, nombre}]. Los pelados, antes que sus variantes.
nlohmann::json teclados(const std::string &palabras, const std::filesystem::path &lista = "/usr/share/X11/xkb/rules/evdev.lst");
std::string nombreTeclado(const std::string &enIngles);
}
