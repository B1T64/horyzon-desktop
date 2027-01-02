// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <chrono>
#include <map>
#include <nlohmann/json.hpp>
#include <string>

namespace horyzon {
bool propio(const std::string &programa); // del escritorio: cerrarlo sería cerrar todo

// Procesador, memoria y temperaturas. Una muestra cuesta tres lecturas de archivo; nadie la pide con un juego en pantalla.
class Sistema {
public:
    Sistema();
    ~Sistema();
    nlohmann::json medir();
    nlohmann::json detalle(); // red y programas que más gastan; solo con el panel abierto
    static nlohmann::json masPesado(); // el programa que más memoria ocupa de los que se pueden cerrar; null si no hay
    static int cerrar(const std::string &programa, const std::vector<int> &procesos, bool aLaFuerza); // cuántos cerró
private:
    void red(nlohmann::json &r, double seg);
    void programas(nlohmann::json &r, double seg);
    struct Medida { unsigned long long cpu = 0; };
    std::map<int, Medida> antes_;
    unsigned long long baja_ = 0, sube_ = 0;
    std::chrono::steady_clock::time_point cuando_{};
    std::string sensor_;
    unsigned long long total_ = 0, libre_ = 0;
    void *nvml_ = nullptr, *placa_ = nullptr;
    int (*temperatura_)(void *, int, unsigned *) = nullptr;
    int (*uso_)(void *, void *) = nullptr;
};
}
