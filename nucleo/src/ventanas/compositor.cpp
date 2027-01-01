// SPDX-License-Identifier: GPL-3.0-only
#include "ventanas/compositor.hpp"
#include <cstdio>

namespace horyzon {
namespace {
class Niri final : public Compositor {
public:
    explicit Niri(const std::string &ruta) : ordenes_(conectar(ruta)), eventos_(conectar(ruta)) { if (eventos_ >= 0) escribir(eventos_, "\"EventStream\"\n"); }
    ~Niri() override { if (ordenes_ >= 0) close(ordenes_); if (eventos_ >= 0) close(eventos_); }
    bool sirve() const { return ordenes_ >= 0 && eventos_ >= 0; }
    const char *nombre() const override { return "niri"; }
    int fd() const override { return eventos_; }
    bool atender(const AlLlegar &f) override {
        return lineas_.leer(eventos_, [&](std::string_view l) { if (const json e = json::parse(l, nullptr, false); e.is_object() && !e.empty() && !e.contains("Ok")) f(e); });
    }
    json ordenar(const json &o) override {
        if (!escribir(ordenes_, o.dump() + "\n")) return {};
        std::string r;
        for (char c; read(ordenes_, &c, 1) == 1 && c != '\n';) r += c;
        json j = json::parse(r, nullptr, false);
        if (j.is_object() && j.contains("Err")) std::fprintf(stderr, "horyzon: niri rechazó %s: %s\n", o.dump().c_str(), j["Err"].dump().c_str());
        return j;
    }
private:
    int ordenes_, eventos_;
    Lineas lineas_;
};
}

std::unique_ptr<Compositor> Compositor::elegir() {
    if (const auto r = entorno("NIRI_SOCKET"); !r.empty()) if (auto n = std::make_unique<Niri>(r); n->sirve()) return n;
    if (const auto f = entorno("HYPRLAND_INSTANCE_SIGNATURE"); !f.empty())
        if (auto h = hyprland::conectado(entorno("XDG_RUNTIME_DIR") + "/hypr/" + f)) return h;
    return nullptr;
}
}
