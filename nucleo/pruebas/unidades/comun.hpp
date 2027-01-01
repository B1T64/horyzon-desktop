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
#include <unistd.h>

using Catch::Approx;

struct Carpeta { // vacía y propia de la prueba
    std::filesystem::path r = std::filesystem::temp_directory_path() / ("horyzon-prueba-" + std::to_string(getpid()));
    Carpeta() { std::filesystem::create_directories(r); }
    ~Carpeta() { std::filesystem::remove_all(r); }
    void escribir(const std::string &n, const std::string &t) const { std::filesystem::create_directories((r / n).parent_path()); std::ofstream(r / n) << t; }
    std::string leer(const std::string &n) const { std::ifstream f(r / n); return {std::istreambuf_iterator<char>(f), {}}; }
};
