// SPDX-License-Identifier: GPL-3.0-only
// Lo que dice el pieza.json de un complemento, y la copia que se lanza.
#pragma once
#include <expected>
#include <filesystem>
#include <nlohmann/json.hpp>
#include <string>
#include <vector>

namespace horyzon {
using json = nlohmann::json;
struct Manifiesto {
    static constexpr int api = 1; // cambia cuando una pieza vieja dejaría de andar
    static constexpr int mediaHora = 30;
    static constexpr std::size_t letrasNombre = 40;
    std::string id, nombre, icono, programa;
    std::vector<std::string> internet; // direcciones exactas: las baja el motor y le pasa el texto
    int cadaMinutos = mediaHora;
    int cadaSegundos = 0; // cada cuánto se la despierta; 0, nunca
    bool sonido = false;  // recibe cuán fuerte suena cada tono
};
bool idBuena(std::string_view t);        // el nombre de la carpeta: minúsculas, números y guiones
bool nombreDeIcono(std::string_view t);  // "money-symbolic"; nunca una ruta ni una dirección
bool direccionBuena(std::string_view t); // https, un sitio con nombre de letras comunes, y nada más
std::string limpio(std::string_view t, size_t letras); // sin saltos ni caracteres que dan vuelta el texto, y con tope

// El error es para mostrar. La id es el nombre de la carpeta.
std::expected<Manifiesto, std::string> leerManifiesto(const std::filesystem::path &carpeta, const std::string &id);
// Solo archivos y carpetas comunes, hasta 20 MB. Queda sin permiso de escritura. Devuelve el error, o vacío.
std::string copiarPieza(const std::filesystem::path &de, const std::filesystem::path &a);
bool mismaPieza(const std::filesystem::path &a, const std::filesystem::path &b); // nombres, permiso de ejecución y contenido
void borrarPieza(const std::filesystem::path &c);
}
