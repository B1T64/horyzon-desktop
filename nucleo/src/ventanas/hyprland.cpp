// SPDX-License-Identifier: GPL-3.0-only
// Hyprland, por sus dos sockets: uno recibe órdenes y el otro avisa. Lo que es traducir, sin sockets, está en hyprland_traduccion.cpp.
#include "ventanas/compositor.hpp"
#include "ventanas/grupos.hpp"
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <filesystem>

namespace horyzon::hyprland {
namespace {
constexpr std::string_view urgente = "urgent>>"; // así empieza el aviso; sigue la dirección de la ventana
constexpr int completa = 2;                      // el bit de "fullscreen" que es pantalla completa; el otro es agrandada
constexpr size_t porLectura = 8192;              // bytes: una respuesta con varias ventanas entra en una o dos
constexpr double holgura = .02;                  // de la pantalla: menos que eso es el espacio entre ventanas, no un cambio a mano

class Hyprland final : public Compositor {
public:
    explicit Hyprland(std::string carpeta) : carpeta_(std::move(carpeta)), eventos_(conectar(carpeta_ + "/.socket2.sock")) {}
    ~Hyprland() override { if (eventos_ >= 0) close(eventos_); }
    bool sirve() const { return eventos_ >= 0; }
    const char *nombre() const override { return "hyprland"; }
    int fd() const override { return eventos_; }
    void empezar(const AlLlegar &f) override {
        for (const auto &e : leer()) f(e);
        for (const auto &[k, e] : estado_.escritorios) { auto &v = vistas_[k]; for (const auto *w : enMosaico(k)) { v.orden.push_back(w->id); conocidas_.insert(w->id); } } // lo que ya estaba queda como está
    }
    bool atender(const AlLlegar &f) override {
        // Se pregunta todo una sola vez por tanda: son pocas ventanas y así no hay estados a medias.
        bool cambio = false;
        const bool sigue = lineas_.leer(eventos_, [&](std::string_view l) {
            if (l.starts_with(urgente)) urgentes_.insert(std::strtoull(std::string(l.substr(urgente.size())).c_str(), nullptr, hexadecimal));
            cambio |= !l.starts_with("activelayout") && !l.starts_with("submap") && !l.starts_with("openlayer"); // al cerrarse un panel se hace lo que esperaba
        });
        if (!cambio) return sigue;
        auto es = leer();
        if (revisar()) es = leer();
        for (const auto &e : es) f(e);
        return sigue;
    }
    json ordenar(const json &o) override {
        if (o.is_string()) return preguntar(o);
        if (!o.is_object() || !o.contains("Action")) return {};
        const std::string &a = o["Action"].begin().key();
        const json &d = o["Action"].begin().value();
        if (a == "SetWindowWidth" && d.at("change").contains("SetProportion")) ancho(d.at("id"), d["change"]["SetProportion"].get<double>() / 100);
        else if (a == "UnsetWindowMaximizedToEdges") { if (agrandadas_.contains(d.at("id"))) mandar(achicar(d.at("id"))); }
        else if (a == "ToggleOverview") vistaGeneral();
        else if (a == "FocusWorkspaceUp" || a == "FocusWorkspaceDown") irAlLado(a.ends_with("Down"));
        else if (a == "FocusWindowOrWorkspaceUp" || a == "FocusWindowOrWorkspaceDown") enfocarOIrAlLado(a.ends_with("Down"));
        else {
            const auto cs = traductor_.ordenes(o);
            if (cs.empty() && a != "SetWindowWidth") return {{"Err", "Hyprland no sabe hacer " + a}};
            mandar(cs);
        }
        return {{"Ok", "Handled"}};
    }
    bool acomodar(const std::string &forma, Id principal) override {
        leer();
        const auto *e = estado_.enfocado();
        if (!e) return true;
        auto &v = vistas_[e->id];
        v.forma = forma;
        v.partes.clear();
        v.firme = true;
        v.principal = principal ? principal : foco();
        armar(e->id);
        return true;
    }

private:
    // Cómo está repartido un escritorio. Hyprland parte siempre en dos (su espiral): los cuadros parejos se los arma Horyzon.
    struct Vista {
        std::vector<Id> orden;
        std::string forma; // vacía: en cuadros
        std::vector<double> partes;
        bool firme = false; // se pidió y todavía no se hizo: va con estas partes, sin medir las de la pantalla
        bool falta = false; // algo cambió y todavía no se repartió
        Id principal = 0;   // la que se pidió que sea la grande
    };

    std::string hablar(const std::string &que) const {
        const int s = conectar(carpeta_ + "/.socket.sock");
        std::string r;
        if (s < 0) return r;
        if (escribir(s, que)) { char b[porLectura]; for (ssize_t n; (n = read(s, b, sizeof b)) > 0;) r.append(b, n); }
        close(s);
        return r;
    }
    json pedir(const std::string &que) const { json j = json::parse(hablar(que), nullptr, false); return j.is_discarded() ? json::array() : j; }
    // Todas juntas: Hyprland no dibuja en el medio, así que no se ven los pasos.
    void mandar(const std::vector<std::string> &cs) const {
        if (cs.empty()) return;
        std::string junto = cs.size() > 1 ? "[[BATCH]]" : "";
        for (const auto &c : cs) junto += c + (cs.size() > 1 ? ";" : "");
        std::string r = hablar(junto);
        for (size_t i; (i = r.find("ok")) != std::string::npos;) r.erase(i, 2);
        std::erase_if(r, [](unsigned char c) { return std::isspace(c); });
        if (!r.empty() && !r.contains("didn'tchange") && !r.contains("Previousworkspacedoesn'texist")) std::fprintf(stderr, "horyzon: Hyprland rechazó algo de %s: %s\n", junto.c_str(), r.c_str());
    }

    std::vector<json> leer() {
        const json m = pedir("j/monitors");
        json vs = pedir("j/clients");
        const json activa = pedir("j/activewindow");
        for (const auto &x : m) if (x.value("focused", false)) {
            traductor_.x = x.value("x", 0.); traductor_.y = x.value("y", 0.) + x.at("reserved").at(1).get<double>();
            estado_.anchoPantalla = x.at("width").get<double>() / x.at("scale").get<double>();
        }
        agrandadas_.clear(); completas_.clear(); juntas_.clear();
        std::set<Id> estan;
        for (auto &v : vs) {
            const Id id = std::strtoull(v.at("address").get<std::string>().c_str(), nullptr, hexadecimal);
            estan.insert(id);
            if (v.at("address") == activa.value("address", "")) urgentes_.erase(id);
            v["urgent"] = urgentes_.contains(id);
            if (const int f = v.value("fullscreen", 0); f & completa) completas_.insert(id); else if (f) agrandadas_.insert(id);
            if (v.contains("grouped") && !v["grouped"].empty()) juntas_.insert(id);
        }
        std::erase_if(urgentes_, [&](Id i) { return !estan.contains(i); });
        auto es = eventos(vs, pedir("j/workspaces"), m, activa);
        for (const auto &e : es) estado_.leer(e);
        return es;
    }
    json preguntar(const std::string &que) {
        if (que == "Outputs") {
            json r = json::object();
            for (const auto &m : pedir("j/monitors")) r[m.at("name").get<std::string>()] = {{"logical", {{"width", m.at("width").get<double>() / m.at("scale").get<double>()}, {"height", m.at("height").get<double>() / m.at("scale").get<double>()}}}};
            return {{"Ok", {{"Outputs", r}}}};
        }
        const auto es = leer();
        if (que == "Windows") return {{"Ok", {{que, es[1]["WindowsChanged"]["windows"]}}}};
        if (que != "Workspaces") return {};
        // Como en niri, el último está siempre vacío. En Hyprland no existe hasta que algo entra: se da el número que le tocaría.
        json l = es[0]["WorkspacesChanged"]["workspaces"];
        if (const auto *f = estado_.enfocado()) if (const Id n = nuevo(f->salida)) l.push_back({{"id", n}, {"idx", n}, {"name", nullptr}, {"output", f->salida}, {"is_active", false}, {"is_focused", false}});
        return {{"Ok", {{que, l}}}};
    }

    Id foco() const { const auto *v = estado_.ventanaEnfocada(); return v ? v->id : 0; }
    std::vector<const Ventana *> enMosaico(Id escritorio) const {
        std::vector<const Ventana *> vs;
        for (const auto &[k, v] : estado_.ventanas) if (v.escritorio == escritorio && !v.flotante) vs.push_back(&v);
        return vs;
    }
    // Los números que siguen al último usado; 0 si el último ya está vacío.
    Id nuevo(const std::string &salida) const {
        const Escritorio *u = nullptr;
        int n = 0;
        for (const auto &[k, e] : estado_.escritorios) { n = std::max(n, e.indice); if (e.salida == salida && e.indice > 0 && (!u || e.indice > u->indice)) u = &e; }
        return u && std::ranges::none_of(estado_.ventanas, [&](const auto &v) { return v.second.escritorio == u->id; }) ? 0 : Id(n) + 1;
    }
    void irAlLado(bool abajo) {
        leer();
        const auto *f = estado_.enfocado();
        if (!f) return;
        const Escritorio *a = nullptr;
        for (const auto &[k, e] : estado_.escritorios)
            if (e.salida == f->salida && e.indice > 0 && (abajo ? e.indice > f->indice && (!a || e.indice < a->indice) : e.indice < f->indice && (!a || e.indice > a->indice))) a = &e;
        if (const Id n = a ? a->id : abajo ? nuevo(f->salida) : 0) mandar({"dispatch workspace " + std::to_string(static_cast<std::int64_t>(n))});
    }
    void enfocarOIrAlLado(bool abajo) { // si no hay otra ventana para ese lado, el foco queda donde estaba
        const json antes = pedir("j/activewindow");
        mandar({abajo ? "dispatch movefocus d" : "dispatch movefocus u"});
        if (pedir("j/activewindow").value("address", "") == antes.value("address", "")) irAlLado(abajo);
    }
    // Hyprland no trae vista general. Si está el complemento hyprexpo se usa; si no, el buscador de Horyzon.
    void vistaGeneral() {
        if (hablar("dispatch hyprexpo:expo toggle") == "ok") return;
        std::error_code e;
        mandar(traductor_.ordenes(ordenes::lanzar({std::filesystem::read_symlink("/proc/self/exe", e).string(), "mostrar", "buscador"})));
    }
    static std::vector<std::string> achicar(Id v) { return {"dispatch focuswindow " + dir(v), "dispatch fullscreenstate 0 0 set"}; }

    // Entró o salió una ventana del escritorio de adelante: se reparte de nuevo. Moverlas o cambiarles el ancho a mano no lo dispara.
    bool revisar() {
        std::erase_if(vistas_, [&](const auto &x) { return !estado_.escritorios.contains(x.first); });
        // También en los otros escritorios: se reparten al llegar.
        for (const auto &[k, e] : estado_.escritorios) {
            auto &v = vistas_[k];
            const auto vs = enMosaico(k);
            v.falta |= v.firme || vs.size() != v.orden.size() || !std::ranges::all_of(vs, [&](auto *w) { return std::ranges::contains(v.orden, w->id); });
        }
        const auto *e = estado_.enfocado();
        if (!e || e->nombre == Estado::cajon) return false;
        auto &v = vistas_[e->id];
        const auto vs = enMosaico(e->id);
        if (!v.falta) return false;
        // Arrastrarla con el mouse la pone a flotar hasta que se suelta, y cambiar el foco cortaría el arrastre.
        if (const auto *w = estado_.ventanaEnfocada(); w && w->flotante && std::ranges::contains(v.orden, w->id)) return false;
        // Con un juego o un video a pantalla completa, se espera a que termine.
        if (std::ranges::any_of(vs, [&](auto *w) { return completas_.contains(w->id); })) return false;
        if (vs.empty()) { v = {}; return false; }
        return armar(e->id);
    }
    // Con un panel de teclado abierto, Hyprland no cambia el foco y todo entraría en cualquier lado: se espera a que se cierre.
    bool libre(const std::vector<const Ventana *> &vs) const {
        const auto otra = std::ranges::find_if(vs, [&](auto *w) { return w->id != foco(); });
        if (otra == vs.end()) return true;
        mandar({"dispatch focuswindow " + dir((*otra)->id)});
        return std::strtoull(pedir("j/activewindow").value("address", "0").c_str(), nullptr, hexadecimal) == (*otra)->id;
    }
    bool armar(Id escritorio) {
        auto &v = vistas_[escritorio];
        auto vs = enMosaico(escritorio);
        const auto antes = [&](const Ventana *w) { return std::ranges::find(v.orden, w->id) - v.orden.begin(); };
        const auto nueva = [&](const Ventana *w) { return !conocidas_.contains(w->id); };
        // Como se ven ahora, por si las cambiaste de lugar; las recién abiertas, al final.
        std::ranges::sort(vs, {}, [&](const Ventana *w) { return std::tuple(nueva(w), nueva(w) ? 0 : std::lround(w->x), nueva(w) ? 0 : std::lround(w->y), antes(w), w->id); });
        if (v.forma == "pestanas" && vs.size() > 1 && std::ranges::all_of(vs, [&](auto *w) { return juntas_.contains(w->id); })) { anotar(v, vs); return false; } // entró sola a las pestañas
        if (!libre(vs)) return false;
        if (!v.firme) medir(v, vs);
        if (v.forma == "principal" && v.principal) std::ranges::stable_partition(vs, [&](auto *w) { return w->id == v.principal; });
        anotar(v, vs);
        const auto junta = std::ranges::find_if(vs, [&](auto *w) { return juntas_.contains(w->id); });
        std::vector<std::string> cs;
        if (vs.size() > 1) for (const auto *w : vs) if (agrandadas_.contains(w->id) || completas_.contains(w->id)) cs = achicar(w->id);
        std::ranges::move(Reparto{v.orden, v.forma, v.partes, foco(), junta == vs.end() ? 0 : (*junta)->id}.ordenes(), std::back_inserter(cs));
        mandar(cs);
        return !cs.empty();
    }
    void anotar(Vista &v, const std::vector<const Ventana *> &vs) {
        v.firme = v.falta = false;
        v.orden.clear();
        for (const auto *w : vs) { v.orden.push_back(w->id); conocidas_.insert(w->id); }
        std::erase_if(conocidas_, [&](Id i) { return !estado_.ventanas.contains(i); });
    }
    // Si agrandaste una columna con el mouse, se respeta mientras siga habiendo la misma cantidad de columnas.
    void medir(Vista &v, const std::vector<const Ventana *> &vs) const {
        const auto comunes = partes(v.forma, int(vs.size()));
        if (v.partes.size() != comunes.size()) v.partes = comunes;
        std::set<long> xs;
        double fin = 0;
        for (const auto *w : vs) { if (conocidas_.contains(w->id)) xs.insert(std::lround(w->x)); fin = std::max(fin, w->x + w->ancho); }
        if (xs.size() != comunes.size() || xs.size() < 2) return;
        std::vector<double> bordes(xs.begin(), xs.end());
        bordes.push_back(fin);
        std::vector<double> vistas;
        for (size_t i = 0; i + 1 < bordes.size(); ++i) vistas.push_back((bordes[i + 1] - bordes[i]) / (fin - bordes[0]));
        for (size_t i = 0; i < vistas.size(); ++i) if (std::abs(vistas[i] - v.partes[i]) > holgura) { v.partes = vistas; return; }
    }
    void ancho(Id id, double parte) {
        leer();
        const auto i = estado_.ventanas.find(id);
        if (i == estado_.ventanas.end() || i->second.flotante) return;
        const Id escritorio = i->second.escritorio;
        auto &v = vistas_[escritorio];
        if (v.forma == "espiral") return mandar({"dispatch resizewindowpixel exact " + std::to_string(std::lround(parte * 100)) + "% " + std::to_string(std::lround(i->second.alto)) + "," + dir(id)});
        medir(v, enMosaico(escritorio));
        std::set<long> xs;
        for (const auto *w : enMosaico(escritorio)) xs.insert(std::lround(w->x));
        const auto c = size_t(std::distance(xs.begin(), xs.find(std::lround(i->second.x))));
        if (xs.size() < 2 || xs.size() != v.partes.size()) return; // una sola columna: Hyprland no deja lugar vacío al lado
        const double resto = (1 - parte) / (1 - v.partes[c]);
        for (size_t k = 0; k < v.partes.size(); ++k) v.partes[k] = k == c ? parte : v.partes[k] * resto;
        v.firme = true;
        if (const auto *e = estado_.enfocado(); e && e->id == escritorio) armar(escritorio); // si no, al llegar
    }

    std::string carpeta_;
    int eventos_;
    Lineas lineas_;
    Traductor traductor_;
    Estado estado_;
    std::map<Id, Vista> vistas_;
    std::set<Id> conocidas_, agrandadas_, completas_, juntas_, urgentes_;
};
}

std::unique_ptr<Compositor> conectado(const std::string &carpeta) {
    auto h = std::make_unique<Hyprland>(carpeta);
    return h->sirve() ? std::move(h) : nullptr;
}
}
