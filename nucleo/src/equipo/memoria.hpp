// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <chrono>
#include <filesystem>
#include <optional>

namespace horyzon {
// Avisa cuando queda poca memoria. No mira cada rato: el núcleo despierta al motor cuando los programas ya esperan por ella (PSI).
class Apuro {
public:
    using Reloj = std::chrono::steady_clock;
    static constexpr std::chrono::minutes sinInsistir{5};
    static constexpr double parteLibre = .1; // con menos de esto libre, es poca
    explicit Apuro(const std::filesystem::path &presion = "/proc/pressure/memory", std::filesystem::path cuenta = "/proc/meminfo");
    Apuro(const Apuro &) = delete;
    Apuro &operator=(const Apuro &) = delete;
    ~Apuro();
    int fd() const { return fd_; }   // se espera con POLLPRI; -1 si el núcleo no sabe avisar
    bool atender();                  // false = dejó de servir y no hay que escucharlo más
    std::optional<double> poca(Reloj::time_point ahora); // los GB que quedan, si hay que decirlo; no repite antes de sinInsistir
    static bool esPoca(double libre, double total) { return total > 0 && libre < total * parteLibre; }

private:
    int fd_ = -1;
    std::filesystem::path cuenta_;
    std::optional<Reloj::time_point> dicho_;
};
}
