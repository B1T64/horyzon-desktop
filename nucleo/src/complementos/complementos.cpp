// SPDX-License-Identifier: GPL-3.0-only
#include "complementos/complementos.hpp"
#include "base/enchufe.hpp"
#include <algorithm>

namespace horyzon {
namespace fs = std::filesystem;
namespace {
constexpr size_t masTexto = 64 * kibi;  // de lo que se baja
constexpr size_t deUnaLectura = 16 * kibi;
constexpr auto sinDatos = "No pude bajar sus datos. Pruebo de nuevo en un minuto";
constexpr auto reintento = std::chrono::minutes(1);
constexpr auto pacienciaPrueba = std::chrono::seconds(10);
constexpr auto sinEncierro = "En esta PC no se pueden encerrar, así que no corren";

std::vector<std::string> curl(std::string url) {
    std::string proto = "=https";
    if (const auto falso = entorno("HORYZON_RED"); !falso.empty()) { // el servidor de mentira de las pruebas
        url = falso + url.substr(url.find('/', std::string_view("https://").size()));
        proto = "=http";
    }
    // Sin -L: si el sitio manda a otro, no va. Sin su configuración (-q), sin galletas, y [] no son comodines (-g).
    return {"curl", "-q", "-g", "-sS", "--proto", proto, "--max-filesize", std::to_string(masTexto), "--max-time", "10", "-A", "horyzon", "-w", "\n%{http_code} %{exitcode}", "--", url};
}
}

// systemd-run por fuera pone los topes; bwrap por dentro saca la pantalla, los archivos, internet y los demás programas.
std::vector<std::string> Complementos::encerrada(const fs::path &carpeta, const std::string &programa) {
    std::vector<std::string> r{"systemd-run", "--user", "--scope", "--quiet", "--collect", "-p", "CPUQuota=5%", "-p", "MemoryMax=64M", "-p", "MemorySwapMax=0", "-p", "TasksMax=16",
                               "bwrap", "--unshare-all", "--unshare-user", "--disable-userns", "--die-with-parent", "--new-session", "--clearenv", "--ro-bind", "/usr", "/usr", "--symlink", "usr/bin", "/bin", "--symlink", "usr/lib", "/lib",
                               "--symlink", "usr/lib64", "/lib64",
                               "--ro-bind-try", "/etc/alternatives", "/etc/alternatives", // en Debian y Ubuntu, /usr/bin/lua es un enlace que pasa por ahí
                               "--proc", "/proc", "--dev", "/dev"};
    if (!carpeta.empty()) r.insert(r.end(), {"--ro-bind", carpeta.string(), "/pieza", "--chdir", "/pieza"});
    r.push_back(carpeta.empty() ? programa : "/pieza/" + programa);
    return r;
}

Complementos::Complementos(Lugares l, std::function<void(const json &)> decir, Encerrar encerrar) : lugares_(std::move(l)), decir_(std::move(decir)), encerrar_(std::move(encerrar)) {}

fs::path Complementos::original(const std::string &id) const {
    std::error_code e;
    if (!idBuena(id)) return {};
    for (const auto &c : lugares_.carpetas) if (fs::is_directory(c / id, e)) return c / id;
    return {};
}
std::expected<Manifiesto, std::string> Complementos::aceptada(const std::string &id) const {
    const auto de = original(id);
    if (de.empty()) return std::unexpected("Ya no está instalada");
    const auto copia = lugares_.aceptadas / id;
    if (std::error_code e; !fs::is_directory(copia, e)) return std::unexpected("Falta que la aceptes");
    if (!mismaPieza(de, copia)) return std::unexpected("Cambió: hay que aceptarla de nuevo");
    return leerManifiesto(copia, id);
}

json Complementos::lista() const {
    std::map<std::string, json> r;
    for (const auto &c : lugares_.carpetas) {
        std::error_code e;
        for (const auto &x : fs::directory_iterator(c, e)) {
            const auto id = x.path().filename().string();
            if (!x.is_directory(e) || r.contains(id)) continue;
            const auto f = leerManifiesto(x.path(), id);
            r[id] = f ? json{{"id", id}, {"nombre", f->nombre}, {"icono", f->icono}, {"error", ""}, {"aceptada", aceptada(id).has_value()}}
                      : json{{"id", id}, {"nombre", limpio(id, Manifiesto::letrasNombre)}, {"icono", "dialog-warning-symbolic"}, {"error", f.error()}, {"aceptada", false}};
        }
    }
    json l = json::array();
    for (auto &[id, x] : r) l.push_back(std::move(x));
    return l;
}
void Complementos::preparar(const std::string &id) {
    const auto de = original(id), copia = lugares_.aceptadas / (id + ".nueva");
    json r{{"tipo", "permiso"}, {"id", id}, {"error", de.empty() ? "No está instalada" : copiarPieza(de, copia)}};
    if (r["error"] == "") {
        const auto f = leerManifiesto(copia, id); // de la copia: lo que se muestra es lo que va a correr
        if (f) r.update({{"nombre", f->nombre}, {"icono", f->icono}, {"internet", f->internet}, {"sonido", f->sonido}});
        else r["error"] = f.error();
    }
    decir_(r);
}
void Complementos::aceptar(const std::string &id) {
    if (original(id).empty()) return;
    const auto copia = lugares_.aceptadas / id, nueva = lugares_.aceptadas / (id + ".nueva");
    std::error_code e;
    if (!fs::is_directory(nueva, e)) return;
    puestas_.erase(id);
    borrarPieza(copia);
    fs::permissions(nueva, fs::perms::owner_all, e); // sin permiso de escritura no se puede mover
    fs::rename(nueva, copia, e);
    fs::permissions(copia, fs::perms::owner_read | fs::perms::owner_exec, e);
}

void Complementos::contar(const std::string &id, const json &muestra, const std::string &error) const { decir_({{"tipo", "complemento"}, {"id", id}, {"muestra", muestra}, {"error", error}}); }
void Complementos::poner(const std::vector<std::string> &ids) {
    std::erase_if(puestas_, [&](const auto &p) { return !std::ranges::contains(ids, p.first); });
    for (const auto &id : ids) {
        if (puestas_.contains(id)) continue;
        const auto f = aceptada(id);
        if (!f) { contar(id, nullptr, f.error()); continue; }
        if (encierro_ == Encierro::no) { contar(id, nullptr, sinEncierro); continue; }
        puestas_.emplace(id, Puesta{*f, Pieza(f->nombre, encerrar_(lugares_.aceptadas / id, f->programa), f->sonido), std::vector<Bajada>(f->internet.size())});
        contar(id, nullptr, ""); // ya puede: se va lo que decía antes
    }
    if (puestas_.empty() || encierro_ != Encierro::sinProbar) return;
    prueba_ = std::make_unique<Proceso>(encerrar_({}, "/usr/bin/pwd")); // encerrada contesta "/"
    encierro_ = Encierro::probando;
    pruebaHasta_ = Pieza::Reloj::now() + pacienciaPrueba;
    if (prueba_->salida() < 0) sinEncerrar();
}
void Complementos::sinEncerrar() {
    prueba_.reset();
    encierro_ = Encierro::no;
    for (const auto &[id, p] : puestas_) contar(id, nullptr, sinEncierro);
    puestas_.clear();
}
void Complementos::leerPrueba() {
    char b[deUnaLectura];
    const ssize_t n = read(prueba_->salida(), b, sizeof b);
    if (n < 0 && (errno == EAGAIN || errno == EINTR)) return;
    if (n <= 0) return sinEncerrar();
    prueba_.reset();
    encierro_ = Encierro::anda;
}

void Complementos::hacer(const std::string &id, const std::string &que, Hora t) {
    static constexpr std::string_view clics[] = {"izquierdo", "derecho", "medio", "arriba", "abajo"};
    if (que == "preparar") return preparar(id);
    if (que == "aceptar") return aceptar(id);
    if (que == "probar" && encierro_ == Encierro::no) encierro_ = Encierro::sinProbar; // al ponerlas se fija otra vez
    const auto i = puestas_.find(id);
    if (i == puestas_.end()) return;
    if (que == "probar") {
        i->second.pieza.probarDeNuevo();
        for (auto &b : i->second.bajadas) b.cuando = {};
    } else if (std::ranges::contains(clics, que)) i->second.pieza.clic(que, t);
}
void Complementos::sonar(const std::vector<int> &bandas, Hora t) {
    bandas_ = bandas;
    for (auto &[id, p] : puestas_) if (p.manifiesto.sonido) p.pieza.sonido(bandas, t);
}
void Complementos::pausar(bool si) {
    if (std::exchange(pausa_, si) == si || !si) return;
    for (auto &[id, p] : puestas_) {
        p.pieza.parar();
        for (auto &b : p.bajadas) if (b.curl) { b.curl.reset(); b.cuando = {}; } // quedó a medias: se pide al volver
    }
}

void Complementos::despertar(Puesta &p, Hora t) {
    const std::chrono::seconds cada(p.manifiesto.cadaSegundos);
    if (cada == cada.zero() || !p.pieza.lista() || t < p.rato) return;
    p.rato = t - t.time_since_epoch() % cada + cada; // a la misma hora para todas: la PC se despierta una sola vez
    p.pieza.rato(t);
}
void Complementos::bajar(Puesta &p, Hora t) {
    for (size_t i = 0; i < p.bajadas.size(); ++i) {
        auto &b = p.bajadas[i];
        if (b.curl || t < b.cuando) continue;
        b.cuando = t + std::chrono::minutes(p.manifiesto.cadaMinutos);
        b.viene.clear();
        b.curl = std::make_unique<Proceso>(curl(p.manifiesto.internet[i]));
        if (b.curl->salida() < 0) { b.curl.reset(); b.cuando = t + reintento; }
    }
}
void Complementos::leerBajada(Puesta &p, size_t i, Hora t) {
    auto &b = p.bajadas[i];
    char x[deUnaLectura];
    const ssize_t n = read(b.curl->salida(), x, sizeof x);
    if (n < 0 && (errno == EAGAIN || errno == EINTR)) return;
    if (n > 0) {
        b.viene.append(x, n);
        if (b.viene.size() > 2 * masTexto) b.curl.reset(); // curl ya corta antes; por las dudas
        return;
    }
    b.curl.reset();
    constexpr std::string_view bien = "\n200 0";
    if (!b.viene.ends_with(bien)) { // lo de antes sigue sirviendo
        b.cuando = t + reintento;
        if (!b.tiene) contar(p.manifiesto.id, p.pieza.muestra(), sinDatos);
        return;
    }
    b.viene.resize(b.viene.size() - bien.size());
    b.texto = json(std::exchange(b.viene, {})).dump(-1, ' ', false, json::error_handler_t::replace);
    b.texto = json::parse(b.texto).get<std::string>(); // lo que no era texto, cambiado por un signo: así no falla al mandarlo
    b.tiene = true;
    p.pieza.dato(int(i), b.texto, t);
}

void Complementos::tic(Hora t) {
    if (encierro_ == Encierro::probando && t >= pruebaHasta_) sinEncerrar();
    if (encierro_ != Encierro::anda) return;
    for (auto &[id, p] : puestas_) {
        if (!pausa_) {
            p.pieza.tic(t);
            if (!p.pieza.apagada()) bajar(p, t);
        }
        const bool lista = p.pieza.lista();
        if (lista && !p.saludada) for (size_t i = 0; i < p.bajadas.size(); ++i) if (p.bajadas[i].tiene) p.pieza.dato(int(i), p.bajadas[i].texto, t); // recién abierta: lo último que se bajó
        if (lista && !p.saludada && p.manifiesto.sonido) p.pieza.sonido(bandas_, t); // aunque no suene nada: así ya dibuja algo
        p.saludada = p.pieza.lista();
        despertar(p, t);
        if (p.pieza.tomarCambio()) contar(id, p.pieza.muestra(), p.pieza.apagada() ? "Falló tres veces seguidas" : "");
    }
}
std::optional<Complementos::Hora> Complementos::pendiente() const {
    if (encierro_ == Encierro::probando) return pruebaHasta_;
    if (encierro_ != Encierro::anda || pausa_) return {};
    std::optional<Hora> r;
    const auto antes = [&](std::optional<Hora> t) { if (t && (!r || *t < *r)) r = t; };
    for (const auto &[id, p] : puestas_) {
        antes(p.pieza.pendiente());
        if (p.manifiesto.cadaSegundos && p.pieza.lista()) antes(p.rato);
        if (!p.pieza.apagada()) for (const auto &b : p.bajadas) if (!b.curl) antes(b.cuando);
    }
    return r;
}
std::vector<std::pair<int, std::function<void()>>> Complementos::avisos() {
    std::vector<std::pair<int, std::function<void()>>> r;
    if (prueba_) r.emplace_back(prueba_->salida(), [this] { leerPrueba(); });
    // Por su nombre: un pedido de la misma vuelta pudo haberla sacado.
    const auto con = [this](const std::string &id, auto f) { if (const auto i = puestas_.find(id); i != puestas_.end()) f(i->second); };
    for (auto &[id, p] : puestas_) {
        if (const int f = p.pieza.fd(); f >= 0) r.emplace_back(f, [con, id] { con(id, [](Puesta &x) { x.pieza.leer(Pieza::Reloj::now()); }); });
        for (size_t i = 0; i < p.bajadas.size(); ++i) if (p.bajadas[i].curl) r.emplace_back(p.bajadas[i].curl->salida(), [this, con, id, i] { con(id, [&](Puesta &x) { if (i < x.bajadas.size() && x.bajadas[i].curl) leerBajada(x, i, Pieza::Reloj::now()); }); });
    }
    return r;
}
}
