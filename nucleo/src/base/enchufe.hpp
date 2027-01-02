// SPDX-License-Identifier: GPL-3.0-only
// Lo mínimo para hablar por sockets Unix y juntar líneas.
#pragma once
#include "base/unidades.hpp"
#include <cerrno>
#include <cstdlib>
#include <filesystem>
#include <cstring>
#include <poll.h>
#include <string>
#include <string_view>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

namespace horyzon {
constexpr int esperaAlLento = 30'000;         // ms: al que dejó de leer se lo espera esto, no para siempre
constexpr size_t deUnaVez = 64 * kibi;        // lo que entra en una tubería de Linux
constexpr int nivelesMaximos = 64;            // de un JSON; los de verdad no pasan de diez
constexpr size_t lineaMaxima = 16 * mebi;     // bytes sin un fin de línea: eso ya no es un mensaje
inline std::string entorno(const char *n, std::string si = "") { const char *v = std::getenv(n); return v && *v ? v : std::move(si); }
inline std::filesystem::path deEstado() { return std::filesystem::path(entorno("XDG_STATE_HOME", entorno("HOME") + "/.local/state")) / "horyzon"; } // lo que se recuerda entre sesiones
inline std::filesystem::path deDatos() { return std::filesystem::path(entorno("XDG_DATA_HOME", entorno("HOME") + "/.local/share")) / "horyzon"; } // lo que instala la persona
inline int conectar(const std::string &ruta) {
    sockaddr_un d{};
    d.sun_family = AF_UNIX;
    if (ruta.empty() || ruta.size() >= sizeof d.sun_path) return -1;
    std::memcpy(d.sun_path, ruta.c_str(), ruta.size() + 1);
    const int s = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (s >= 0 && connect(s, reinterpret_cast<sockaddr *>(&d), sizeof d) == 0) return s;
    if (s >= 0) close(s);
    return -1;
}
inline bool escribir(int fd, std::string_view t) {
    while (!t.empty()) {
        const ssize_t n = write(fd, t.data(), t.size());
        if (n < 0 && errno == EINTR) continue;
        if (n < 0 && errno == EAGAIN) { // está lleno: el otro dejó de leer
            pollfd p{fd, POLLOUT, 0};
            if (poll(&p, 1, esperaAlLento) > 0) continue;
            return false;
        }
        if (n <= 0) return false;
        t.remove_prefix(n);
    }
    return true;
}
// Un JSON con miles de niveles agota la pila al recorrerlo y cierra al motor.
inline bool muyHondo(std::string_view t, int tope = nivelesMaximos) {
    int nivel = 0;
    bool texto = false;
    for (size_t i = 0; i < t.size(); ++i) {
        const char c = t[i];
        if (c == '"') texto = !texto;
        else if (texto) i += c == '\\';
        else if (c == '[' || c == '{') { if (++nivel > tope) return true; }
        else if (c == ']' || c == '}') --nivel;
    }
    return false;
}
struct Lineas { // junta pedazos y entrega líneas enteras; false = se cerró
    std::string resto;
    template <class F> bool leer(int fd, F &&f) {
        char b[deUnaVez];
        const ssize_t n = read(fd, b, sizeof b);
        if (n <= 0) return n < 0 && (errno == EINTR || errno == EAGAIN);
        resto.append(b, n);
        size_t i = 0;
        for (size_t p; (p = resto.find('\n', i)) != std::string::npos; i = p + 1)
            if (const auto l = std::string_view(resto).substr(i, p - i); !muyHondo(l)) f(l);
        resto.erase(0, i);
        return resto.size() < lineaMaxima;
    }
};
}
