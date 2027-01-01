// SPDX-License-Identifier: GPL-3.0-only
// IDEA de cava (MIT, Karl Stavestrand): barras por frecuencia, volumen que se ajusta solo y caída con gravedad. Escrito de cero.
// Dux y Caelestia dejan cava corriendo; acá se escucha solo cuando suena algo y se calla si no cambia nada.
#include "equipo/sonido.hpp"
#include <algorithm>
#include <cmath>
#include <complex>
#include <csignal>
#include <cstring>
#include <fcntl.h>
#include <numbers>
#include <unistd.h>

namespace horyzon {
namespace {
void fourier(std::vector<std::complex<float>> &a) {
    const size_t n = a.size();
    for (size_t i = 1, j = 0; i < n; ++i) { size_t b = n >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) std::swap(a[i], a[j]); }
    for (size_t l = 2; l <= n; l <<= 1) {
        const auto giro = std::polar(1.f, -2 * std::numbers::pi_v<float> / float(l));
        for (size_t i = 0; i < n; i += l) {
            std::complex<float> w = 1;
            for (size_t k = 0; k < l / 2; ++k, w *= giro) { const auto u = a[i + k], t = a[i + k + l / 2] * w; a[i + k] = u + t; a[i + k + l / 2] = u - t; }
        }
    }
}
}

Rayas::Rayas() : cola_(ventana), forma_(ventana) {
    for (int i = 0; i < ventana; ++i) forma_[i] = .5f - .5f * std::cos(2 * std::numbers::pi_v<float> * i / (ventana - 1));
    // De 45 Hz a 10 kHz en saltos iguales al oído; cada raya tiene al menos un valor propio.
    for (int i = 0; i <= cuantas; ++i) cortes_[i] = int(45 * std::pow(10000. / 45, double(i) / cuantas) * ventana / ritmo);
    for (int i = 1; i <= cuantas; ++i) cortes_[i] = std::max(cortes_[i], cortes_[i - 1] + 1);
}

const Rayas::Valores &Rayas::sumar(std::span<const float> m) {
    const size_t n = std::min(m.size(), cola_.size());
    std::copy(cola_.begin() + n, cola_.end(), cola_.begin());
    std::transform(m.end() - n, m.end(), cola_.end() - n, [](float x) { return std::isfinite(x) ? std::clamp(x, -4.f, 4.f) : 0.f; });
    std::vector<std::complex<float>> f(ventana);
    for (int i = 0; i < ventana; ++i) f[i] = cola_[i] * forma_[i];
    fourier(f);
    Valores nuevo{};
    float mayor = 0;
    for (int b = 0; b < cuantas; ++b) {
        float p = 0;
        for (int k = cortes_[b]; k < cortes_[b + 1]; ++k) p = std::max(p, std::abs(f[k]));
        nuevo[b] = p * 4 / ventana * std::pow(2.f, .55f * b); // los agudos traen menos energía: se compensan
        mayor = std::max(mayor, nuevo[b]);
    }
    // El techo sube enseguida y baja despacio, así se ve bien a cualquier volumen. Por debajo de -60 dB es silencio.
    techo_ = std::max({mayor, techo_ * .995f, .02f});
    for (int b = 0; b < cuantas; ++b) {
        const float x = nuevo[b] < .001f ? 0 : std::pow(nuevo[b] / techo_, .7f);
        v_[b] = x >= v_[b] ? v_[b] + (x - v_[b]) * .75f : std::max(x, v_[b] - .09f);
        if (v_[b] < .01f) v_[b] = 0;
    }
    return v_;
}

Oido::Oido() {
    int t[2];
    if (pipe2(t, O_CLOEXEC)) return;
    const auto ritmo = std::to_string(Rayas::ritmo);
    // Pedir trozos largos evita que PipeWire baje su demora por culpa nuestra (Dux #810: se oye un salto).
    const char *a[] = {"pw-record", "--rate", ritmo.c_str(), "--channels", "1", "--format", "f32", "--latency", "50ms", "--raw", "-P",
                       "{ stream.capture.sink=true node.name=horyzon-rayas application.name=horyzon media.name=\"Rayas de la barra\" node.passive=true }", "-", nullptr};
    pid_ = fork();
    if (pid_ == 0) {
        dup2(t[1], STDOUT_FILENO);
        const int nada = open("/dev/null", O_RDWR);
        if (nada >= 0) { dup2(nada, STDIN_FILENO); dup2(nada, STDERR_FILENO); }
        execvp(a[0], const_cast<char **>(a));
        _exit(127);
    }
    close(t[1]);
    fcntl(t[0], F_SETFL, O_NONBLOCK);
    fd_ = t[0];
}
Oido::~Oido() {
    if (pid_ > 0) kill(pid_, SIGTERM);
    if (fd_ >= 0) close(fd_);
}

bool Oido::leer(std::array<int, Rayas::cuantas> &r, bool &cambio) {
    cambio = false;
    for (;;) {
        const ssize_t n = read(fd_, reinterpret_cast<char *>(bloque_.data()) + hay_, sizeof bloque_ - hay_);
        if (n == 0) return false;
        if (n < 0) break;
        if ((hay_ += n) < sizeof bloque_) continue;
        hay_ = 0;
        const auto &v = rayas_.sumar(bloque_);
        for (int i = 0; i < Rayas::cuantas; ++i) r[i] = int(std::lround(v[i] * 24)); // 24 alturas: más no se distingue
        if (r != ultimo_) { ultimo_ = r; cambio = true; }
    }
    return errno == EAGAIN || errno == EINTR;
}
}
