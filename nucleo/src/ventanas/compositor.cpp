// SPDX-License-Identifier: GPL-3.0-only
#include "ventanas/compositor.hpp"
#include <cstdio>

namespace horyzon {
namespace {
class Niri final : public Compositor {
public:
    Niri(std::string ruta, int espera) : ruta_(std::move(ruta)), espera_(espera), ordenes_(conectar(ruta_)), eventos_(conectar(ruta_)) { if (eventos_ >= 0) escribir(eventos_, "\"EventStream\"\n"); }
    ~Niri() override { if (ordenes_ >= 0) close(ordenes_); if (eventos_ >= 0) close(eventos_); }
    bool sirve() const { return ordenes_ >= 0 && eventos_ >= 0; }
    const char *nombre() const override { return "niri"; }
    int fd() const override { return eventos_; }
    bool atender(const AlLlegar &f) override {
        return lineas_.leer(eventos_, [&](std::string_view l) { if (const json e = json::parse(l, nullptr, false); e.is_object() && !e.empty() && !e.contains("Ok")) f(e); });
    }
    json ordenar(const json &o) override {
        const std::string que = o.dump();
        for (int veces = o.is_string() ? 2 : 1; veces > 0; --veces) { // una pregunta se repite; una orden no, que quizás la hizo
            if (const auto r = preguntar(que + "\n")) {
                json j = json::parse(*r, nullptr, false);
                if (j.is_object() && j.contains("Err")) std::fprintf(stderr, "horyzon: niri rechazó %s: %s\n", que.c_str(), j["Err"].dump().c_str());
                return j;
            }
            // Alguna vez niri se olvida de un pedido: antes se lo esperaba para siempre, y con el motor trabado se iba todo el escritorio.
            std::fprintf(stderr, "horyzon: niri no contestó %s: abro la charla de nuevo\n", que.c_str());
            if (ordenes_ >= 0) close(ordenes_);
            ordenes_ = conectar(ruta_);
        }
        return {};
    }
    bool juntas(const json &ordenes) override {
        if (!sabeJuntas_) return false;
        json l = json::array();
        for (const auto &o : ordenes) l.push_back(o.at("Action"));
        // Sin respuesta quizás las hizo: no se repiten. Un niri sin lo nuestro las rechaza, y se le pregunta una vez sola.
        const json r = ordenar({{"Actions", std::move(l)}});
        return sabeJuntas_ = !r.is_object() || !r.contains("Err");
    }
private:
    bool sabeJuntas_ = true;
    std::optional<std::string> preguntar(std::string_view que) const {
        if (!escribir(ordenes_, que)) return std::nullopt;
        std::optional<std::string> r;
        Lineas l;
        pollfd p{ordenes_, POLLIN, 0};
        while (!r) {
            const int n = poll(&p, 1, espera_);
            if (n < 0 && errno == EINTR) continue;
            if (n <= 0 || !l.leer(ordenes_, [&](std::string_view x) { r = x; })) return std::nullopt;
        }
        return r;
    }
    std::string ruta_;
    int espera_, ordenes_, eventos_;
    Lineas lineas_;
};
}

std::unique_ptr<Compositor> Compositor::elegir(int espera) {
    if (const auto r = entorno("NIRI_SOCKET"); !r.empty()) if (auto n = std::make_unique<Niri>(r, espera); n->sirve()) return n;
    if (const auto f = entorno("HYPRLAND_INSTANCE_SIGNATURE"); !f.empty())
        if (auto h = hyprland::conectado(entorno("XDG_RUNTIME_DIR") + "/hypr/" + f)) return h;
    return nullptr;
}
}
