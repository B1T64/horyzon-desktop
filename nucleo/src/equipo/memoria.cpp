// SPDX-License-Identifier: GPL-3.0-only
// Mismo aviso que usan systemd-oomd y Android para cerrar programas; acá solo se pregunta, y mucho antes que ellos.
#include "equipo/memoria.hpp"
#include "base/unidades.hpp"
#include <fcntl.h>
#include <fstream>
#include <poll.h>
#include <string>
#include <unistd.h>

namespace horyzon {
Apuro::Apuro(const std::filesystem::path &presion, std::filesystem::path cuenta) : fd_(open(presion.c_str(), O_RDWR | O_NONBLOCK | O_CLOEXEC)), cuenta_(std::move(cuenta)) {
    // Algún programa esperó 0,2 s en los últimos 2. Sin permisos la ventana tiene que ser múltiplo de 2 s, y el cero del final va incluido.
    static constexpr char cuando[] = "some 200000 2000000";
    if (fd_ >= 0 && write(fd_, cuando, sizeof cuando) < 0) { close(fd_); fd_ = -1; }
}
Apuro::~Apuro() { if (fd_ >= 0) close(fd_); }

bool Apuro::atender() {
    pollfd p{fd_, POLLPRI, 0}; // leer el estado es lo que lo da por visto
    return poll(&p, 1, 0) >= 0 && !(p.revents & (POLLERR | POLLNVAL));
}

std::optional<double> Apuro::poca(Reloj::time_point ahora) {
    if (dicho_ && ahora < *dicho_ + sinInsistir) return {};
    double total = 0, libre = 0, kb = 0;
    std::ifstream f(cuenta_);
    for (std::string k, resto; f >> k >> kb; std::getline(f, resto)) {
        if (k == "MemTotal:") total = kb;
        if (k == "MemAvailable:") libre = kb;
    }
    if (!esPoca(libre, total)) return {};
    dicho_ = ahora;
    return libre / mebi;
}
}
