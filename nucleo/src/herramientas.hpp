// SPDX-License-Identifier: GPL-3.0-only
// Órdenes que esperan a que elijas algo con el mouse. Corren aparte: el escritorio no se entera ni se traba.
#pragma once
#include <functional>
#include <nlohmann/json.hpp>
#include <string>

namespace horyzon {
using Mandar = std::function<bool(const nlohmann::json &)>; // le habla al escritorio que está corriendo
std::string leerQr(const std::string &imagen); // vacío si no hay ninguno
std::string leerTexto(const std::string &imagen, std::string &error); // con Tesseract, en español e inglés
int textoDePantalla(const Mandar &mandar);
int colorDePantalla(const Mandar &mandar);
}
