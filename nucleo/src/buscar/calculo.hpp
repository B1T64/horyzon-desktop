// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <optional>
#include <string>
#include <string_view>

namespace horyzon {
struct Cuenta { std::string resultado, detalle; };
// "15% de 2300", "2(3+4)", "10 km a millas", "0xff", "raiz(2)". Nada si no es una cuenta.
std::optional<Cuenta> calcular(std::string_view texto);
}
