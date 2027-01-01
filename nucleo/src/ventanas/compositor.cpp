// SPDX-License-Identifier: GPL-3.0-only
#include "ventanas/compositor.hpp"
#include <algorithm>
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

class Hyprland final : public Compositor {
public:
    explicit Hyprland(std::string carpeta) : carpeta_(std::move(carpeta)), eventos_(conectar(carpeta_ + "/.socket2.sock")) {}
    ~Hyprland() override { if (eventos_ >= 0) close(eventos_); }
    bool sirve() const { return eventos_ >= 0; }
    const char *nombre() const override { return "hyprland"; }
    int fd() const override { return eventos_; }
    void empezar(const AlLlegar &f) override { mirar(f); }
    bool atender(const AlLlegar &f) override {
        // Se pregunta todo una sola vez por tanda: son pocas ventanas y así no hay estados a medias.
        bool cambio = false;
        const bool sigue = lineas_.leer(eventos_, [&](std::string_view l) { cambio |= !l.starts_with("activelayout") && !l.starts_with("submap") && !l.starts_with("openlayer") && !l.starts_with("closelayer"); });
        if (cambio) mirar(f);
        return sigue;
    }
    json ordenar(const json &o) override {
        if (o == "Outputs") {
            json r = json::object();
            for (const auto &m : pedir("j/monitors")) r[m.at("name").get<std::string>()] = {{"logical", {{"width", m.at("width").get<double>() / m.at("scale").get<double>()}, {"height", m.at("height").get<double>() / m.at("scale").get<double>()}}}};
            return {{"Ok", {{"Outputs", r}}}};
        }
        for (const auto &c : traductor_.ordenes(o)) if (const std::string r = hablar(c); r != "ok" && !r.contains("didn't change")) std::fprintf(stderr, "horyzon: Hyprland rechazó %s: %s\n", c.c_str(), r.c_str());
        return {{"Ok", "Handled"}};
    }
private:
    std::string hablar(const std::string &que) const {
        const int s = conectar(carpeta_ + "/.socket.sock");
        std::string r;
        if (s < 0) return r;
        if (escribir(s, que)) { char b[8192]; for (ssize_t n; (n = read(s, b, sizeof b)) > 0;) r.append(b, n); }
        close(s);
        return r;
    }
    json pedir(const std::string &que) const { json j = json::parse(hablar(que), nullptr, false); return j.is_discarded() ? json::array() : j; }
    void mirar(const AlLlegar &f) {
        const json m = pedir("j/monitors");
        for (const auto &x : m) if (x.value("focused", false)) { traductor_.x = x.value("x", 0.); traductor_.y = x.value("y", 0.) + x.at("reserved").at(1).get<double>(); }
        for (const auto &e : hyprland::eventos(pedir("j/clients"), pedir("j/workspaces"), m, pedir("j/activewindow"))) f(e);
    }
    std::string carpeta_;
    int eventos_;
    Lineas lineas_;
    hyprland::Traductor traductor_;
};

std::string dir(Id v) { char b[32]; std::snprintf(b, sizeof b, "address:0x%llx", static_cast<unsigned long long>(v)); return b; }
std::string comillas(const std::string &s) { std::string r = "'"; for (char c : s) if (c == '\'') r += "'\\''"; else r += c; return r + "'"; }
std::string lugarDe(const json &ref) { if (ref.contains("Index")) return std::to_string(ref["Index"].get<int>()); const Id e = ref.at("Id"); return e == hyprland::idCajon ? "special:cajon" : std::to_string(static_cast<std::int64_t>(e)); }
}

std::unique_ptr<Compositor> Compositor::elegir() {
    if (const auto r = entorno("NIRI_SOCKET"); !r.empty()) if (auto n = std::make_unique<Niri>(r); n->sirve()) return n;
    if (const auto f = entorno("HYPRLAND_INSTANCE_SIGNATURE"); !f.empty())
        if (auto h = std::make_unique<Hyprland>(entorno("XDG_RUNTIME_DIR") + "/hypr/" + f); h->sirve()) return h;
    return nullptr;
}

namespace hyprland {
std::vector<json> eventos(const json &ventanas, const json &escritorios, const json &monitores, const json &activa) {
    struct Monitor { std::string nombre; double x, y; json abierto; bool foco; };
    std::map<int, Monitor> ms;
    for (const auto &m : monitores)
        ms[m.at("id")] = {m.at("name"), m.value("x", 0.), m.value("y", 0.) + m.at("reserved").at(1).get<double>(), m.at("activeWorkspace").at("id"), m.value("focused", false)};
    const std::string foco = activa.is_object() ? activa.value("address", "") : "";
    json es = json::array(), vs = json::array();
    std::vector<json> orden(escritorios.begin(), escritorios.end());
    std::ranges::sort(orden, {}, [](const json &e) { return e.at("id").get<std::int64_t>(); });
    std::string salida;
    for (const auto &[k, m] : ms) if (m.foco || salida.empty()) salida = m.nombre;
    es.push_back({{"id", idCajon}, {"idx", 0}, {"name", Estado::cajon}, {"output", salida}, {"is_active", false}, {"is_focused", false}});
    for (const auto &e : orden) {
        const std::string n = e.at("name");
        if (n.starts_with("special")) continue;
        const auto *m = [&]() -> const Monitor * { for (const auto &[k, x] : ms) if (x.nombre == e.at("monitor").get<std::string>()) return &x; return nullptr; }();
        const bool activo = m && m->abierto == e.at("id");
        es.push_back({{"id", static_cast<Id>(e.at("id").get<std::int64_t>())}, {"idx", e.at("id")}, {"name", n == std::to_string(e.at("id").get<std::int64_t>()) ? json() : json(n)},
            {"output", e.at("monitor")}, {"is_active", activo}, {"is_focused", activo && m->foco}});
    }
    for (const auto &v : ventanas) {
        if (!v.value("mapped", true)) continue;
        const auto i = ms.find(v.value("monitor", 0));
        const double x0 = i == ms.end() ? 0 : i->second.x, y0 = i == ms.end() ? 0 : i->second.y;
        const std::string d = v.at("address");
        const bool guardada = v.at("workspace").at("name").get<std::string>().starts_with("special"), flota = v.value("floating", false);
        vs.push_back({{"id", std::stoull(d, nullptr, 16)}, {"title", v.value("title", "")}, {"app_id", v.value("class", "")}, {"pid", v.value("pid", 0)},
            {"workspace_id", guardada ? idCajon : static_cast<Id>(v.at("workspace").at("id").get<std::int64_t>())}, {"is_focused", d == foco}, {"is_floating", flota}, {"is_urgent", false},
            {"layout", {{"pos_in_scrolling_layout", flota ? json() : json({1, 1})}, {"tile_pos_in_workspace_view", {v.at("at").at(0).get<double>() - x0, v.at("at").at(1).get<double>() - y0}}, {"window_size", v.at("size")}}}});
    }
    return {{{"WorkspacesChanged", {{"workspaces", es}}}}, {{"WindowsChanged", {{"windows", vs}}}}};
}

std::vector<std::string> Traductor::ordenes(const json &o) {
    if (!o.is_object() || !o.contains("Action")) return {};
    const std::string &a = o["Action"].begin().key();
    const json &d = o["Action"].begin().value();
    const auto px = [](double v) { return std::to_string(static_cast<long>(v)); };
    const auto v = [&](const char *k = "id") { return dir(d.at(k).get<Id>()); };
    if (a == "FocusWindow") return {"dispatch focuswindow " + v()};
    if (a == "CloseWindow") return {"dispatch closewindow " + v()};
    if (a == "MoveWindowToFloating") return {"dispatch setfloating " + v()};
    if (a == "ToggleWindowFloating") return {"dispatch togglefloating " + v()};
    if (a == "MaximizeWindowToEdges") return {"dispatch focuswindow " + v(), "dispatch fullscreen 1"};
    if (a == "FullscreenWindow") return {"dispatch focuswindow " + v(), "dispatch fullscreen 0"};
    if (a == "MoveWindowToWorkspace") return {std::string("dispatch movetoworkspace") + (d.at("focus") ? " " : "silent ") + lugarDe(d.at("reference")) + "," + v("window_id")};
    if ((a == "SetWindowWidth" || a == "SetWindowHeight") && !d.at("change").contains("SetFixed")) return {}; // las proporciones son de las columnas de niri
    if (a == "SetWindowWidth") { ancho[d.at("id")] = d.at("change").at("SetFixed"); return {}; }
    if (a == "SetWindowHeight") return {"dispatch resizewindowpixel exact " + std::to_string(ancho[d.at("id")]) + " " + std::to_string(d.at("change").at("SetFixed").get<int>()) + "," + v()};
    if (a == "MoveFloatingWindow") return {"dispatch movewindowpixel exact " + px(x + d.at("x").at("SetFixed").get<double>()) + " " + px(y + d.at("y").at("SetFixed").get<double>()) + "," + v()};
    if (a == "FocusWorkspace") return {"dispatch workspace " + lugarDe(d.at("reference"))};
    if (a == "ToggleOverview") return {"dispatch hyprexpo:expo toggle"}; // complemento oficial; Hyprland no trae vista general
    if (a == "PowerOffMonitors") return {"dispatch dpms off"};
    if (a == "Quit") return {"dispatch exit"};
    if (a == "Spawn") { std::string c = "dispatch exec"; for (const std::string p : d.at("command")) c += " " + comillas(p); return {c}; }
    return {};
}
}
}
