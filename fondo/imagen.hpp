// SPDX-License-Identifier: GPL-3.0-only
// Guardar la foto: .jpg para el escritorio, que pesa diez veces menos; cualquier otro nombre, PPM, sin perder nada.
#pragma once
#include <cstddef>
#include <dlfcn.h>
#include <filesystem>
#include <fstream>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>

namespace imagen {
using Puntos = std::vector<unsigned char>; // rojo, verde, azul y uno que sobra, de abajo hacia arriba

// libjpeg-turbo se busca al usarla, como la placa: compilar no pide nada.
inline std::string jpg(const Puntos &px, int w, int h) {
    using Abrir = void *(); using Cerrar = int(void *); using Soltar = void(unsigned char *);
    using Comprimir = int(void *, const unsigned char *, int, int, int, int, unsigned char **, unsigned long *, int, int, int);
    const std::unique_ptr<void, int (*)(void *)> lib(dlopen("libturbojpeg.so.0", RTLD_NOW | RTLD_LOCAL), [](void *l) { return l ? dlclose(l) : 0; });
    const auto de = [&]<class F>(F *, const char *n) { F *f = lib ? reinterpret_cast<F *>(dlsym(lib.get(), n)) : nullptr; if (!f) throw std::runtime_error("falta libturbojpeg"); return f; };
    Comprimir *const comprimir = de(static_cast<Comprimir *>(nullptr), "tjCompress2"); Soltar *const soltar = de(static_cast<Soltar *>(nullptr), "tjFree"); Cerrar *const cerrar = de(static_cast<Cerrar *>(nullptr), "tjDestroy");
    void *const t = de(static_cast<Abrir *>(nullptr), "tjInitCompress")();
    constexpr int Rgba = 7, ColorEntero = 0, DeAbajo = 2; // TJPF_RGBA, TJSAMP_444 y TJFLAG_BOTTOMUP, en turbojpeg.h
    constexpr int Calidad = 95;                           // de 1 a 100: con menos, el cielo hace escalones
    unsigned char *b = nullptr; unsigned long n = 0;
    const bool bien = t && comprimir(t, px.data(), w, w * 4, h, Rgba, &b, &n, ColorEntero, Calidad, DeAbajo) == 0;
    std::string r; if (bien) r.assign(reinterpret_cast<const char *>(b), n);
    if (b) soltar(b);
    if (t) cerrar(t);
    if (!bien) throw std::runtime_error("no se pudo hacer el jpg");
    return r;
}
inline std::string ppm(const Puntos &px, int w, int h) {
    std::string r = "P6\n" + std::to_string(w) + ' ' + std::to_string(h) + "\n255\n"; r.reserve(r.size() + px.size());
    const size_t ancho = size_t(w) * 4;
    for (size_t y = size_t(h); y-- > 0;) for (size_t x = 0; x < ancho; x += 4) for (size_t i = 0; i < 3; ++i) r += char(px[y * ancho + x + i]);
    return r;
}
// Se escribe aparte y se cambia de nombre: nunca queda una imagen por la mitad.
inline void guardar(const Puntos &px, int w, int h, const std::string &sale) {
    const std::string b = sale.ends_with(".jpg") ? jpg(px, w, h) : ppm(px, w, h);
    { std::ofstream o(sale + ".nuevo", std::ios::binary); o.write(b.data(), std::streamsize(b.size())); if (!o.flush()) throw std::runtime_error("no se pudo escribir " + sale); }
    std::filesystem::rename(sale + ".nuevo", sale);
}
}
