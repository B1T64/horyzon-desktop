// SPDX-License-Identifier: GPL-3.0-only
// Lo que usan todas las pruebas del motor.
#pragma once
#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <filesystem>
#include <fstream>
#include <rapidcheck.h>
#include <string>
extern "C" {
#include <sys/pidfd.h>
}
#include <unistd.h>

using Catch::Approx;

// Forzar un programa usa su ficha (pidfd). valgrind todavía no conoce esa llamada: ahí se saltea lo que la necesita.
inline void hacenFaltaFichas() {
    const int f = pidfd_open(getpid(), 0);
    const bool anda = f >= 0 && !pidfd_send_signal(f, 0, nullptr, 0); // la señal 0 solo pregunta
    if (f >= 0) close(f);
    if (!anda) SKIP("este sistema no deja mandar señales por pidfd");
}

struct Carpeta { // vacía y propia de la prueba
    std::filesystem::path r = std::filesystem::temp_directory_path() / ("horyzon-prueba-" + std::to_string(getpid()));
    Carpeta() { std::filesystem::create_directories(r); }
    ~Carpeta() { std::filesystem::remove_all(r); }
    void escribir(const std::string &n, const std::string &t) const { std::filesystem::create_directories((r / n).parent_path()); std::ofstream(r / n) << t; }
    std::string leer(const std::string &n) const { std::ifstream f(r / n); return {std::istreambuf_iterator<char>(f), {}}; }
};

// Grupos manda sus órdenes en listas: a un niri de mentira le llegan de a una, como las haría el de verdad.
template <class F> auto deAUna(F f) {
    return [f](const auto &o) -> std::decay_t<decltype(o)> {
        if (!o.is_array()) return f(o);
        for (const auto &una : o) f(una);
        return {};
    };
}
