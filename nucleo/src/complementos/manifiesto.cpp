// SPDX-License-Identifier: GPL-3.0-only
#include "complementos/manifiesto.hpp"
#include "base/enchufe.hpp"
#include "base/texto.hpp"
#include <algorithm>
#include <fstream>
#include <map>
#include <sstream>

namespace horyzon {
namespace fs = std::filesystem;
namespace {
constexpr size_t letrasNombre = Manifiesto::letrasNombre, letrasIcono = 80, letrasDireccion = 500, masDirecciones = 4, masArchivos = 200;
constexpr size_t letrasSitio = 253; // lo más largo que puede ser un nombre de internet
constexpr std::uintmax_t masManifiesto = 16 * kibi, masPieza = 20 * mebi;
constexpr size_t bytesDeLetra = 4; // lo más que ocupa una en UTF-8
constexpr size_t primerRenglon = 256; // Linux tampoco lee más que eso para saber con qué se abre
constexpr int minutosMenos = 5, minutosMas = 24 * 60, segundosMas = 60 * 60;

bool solo(std::string_view t, std::string_view demas, size_t tope, bool mayusculas = false) { // letras comunes, números y lo que se diga
    return !t.empty() && t.size() <= tope && std::ranges::all_of(t, [&](char c) { return (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || (mayusculas && c >= 'A' && c <= 'Z') || demas.contains(c); });
}
std::string leerEntero(const fs::path &r) { std::ifstream f(r, std::ios::binary); return {std::istreambuf_iterator<char>(f), {}}; }
bool seEjecuta(const fs::path &r) { return (fs::status(r).permissions() & fs::perms::owner_exec) != fs::perms::none; }

// "#!/usr/bin/env lua" -> "lua", si no está instalado. Adentro del encierro solo hay lo de /usr.
std::string leFalta(const fs::path &programa) {
    std::string renglon(primerRenglon, 0), quien;
    std::ifstream f(programa, std::ios::binary);
    f.read(renglon.data(), primerRenglon);
    renglon.resize(f.gcount());
    if (!renglon.starts_with("#!")) return "";
    std::istringstream palabras(renglon.substr(2, renglon.find('\n') - 2));
    palabras >> quien;
    if (quien.ends_with("/env")) while (palabras >> quien && (quien.starts_with('-') || quien.contains('='))) {} // "env -S A=1 python3 -u"
    const auto nombre = fs::path(quien).filename();
    return fs::exists("/usr/bin" / nombre) ? "" : limpio(nombre.string(), letrasNombre);
}

// Lo que hay adentro, por su nombre desde la carpeta. Sin seguir enlaces: aparecen como lo que son.
std::map<fs::path, fs::file_status> adentro(const fs::path &c) {
    std::map<fs::path, fs::file_status> r;
    for (auto i = fs::recursive_directory_iterator(c); const auto &x : i) {
        if (x.path().filename() == "__pycache__") { i.disable_recursion_pending(); continue; } // lo deja Python al probarla a mano: ni se copia ni es un cambio
        r[x.path().lexically_relative(c)] = x.symlink_status();
        if (r.size() > masArchivos) break; // ya no va a pasar
    }
    return r;
}
// Los de control, y los que esconden o dan vuelta lo que se lee.
bool invisible(std::string_view letra) {
    constexpr unsigned deCada = 6, suParte = 0x3F, todo = 0xFF; // en UTF-8, cada byte que sigue trae seis bits del número
    char32_t n = static_cast<unsigned char>(letra[0]);
    if (letra.size() > 1) n &= todo >> (letra.size() + 1);
    for (const char c : letra.substr(1)) n = n << deCada | (c & suParte);
    static constexpr std::pair<char32_t, char32_t> tramos[] = {{0, 0x1F}, {0x7F, 0x9F}, {0x200B, 0x200F}, {0x2028, 0x202E}, {0x2060, 0x206F}, {0xFEFF, 0xFEFF}};
    return std::ranges::any_of(tramos, [n](const auto &x) { return n >= x.first && n <= x.second; });
}
Manifiesto entender(const json &j, const std::string &id) { // tira el motivo si algo no va
    const auto no = [](const std::string &m) { throw std::runtime_error(m); };
    if (!j.is_object()) no("pieza.json no se entiende");
    if (j.value("api", 0) != Manifiesto::api) no("Está hecha para otra versión de Horyzon");
    static constexpr std::string_view conocidos[] = {"api", "nombre", "icono", "programa", "internet", "cadaMinutos", "cadaSegundos", "sonido"};
    for (const auto &[k, v] : j.items()) if (!std::ranges::contains(conocidos, k)) no("pieza.json pide algo que no conozco: " + limpio(k, letrasNombre));
    Manifiesto f{id, limpio(j.at("nombre").get<std::string>(), letrasNombre), j.at("icono"), j.at("programa"), j.value("internet", std::vector<std::string>{}), j.value("cadaMinutos", Manifiesto{}.cadaMinutos), j.value("cadaSegundos", 0), j.value("sonido", false)};
    if (f.nombre.empty()) no("No tiene nombre");
    if (!nombreDeIcono(f.icono)) no("El ícono va por su nombre");
    if (!solo(f.programa, "-_.", letrasNombre, true) || f.programa.starts_with('.')) no("El programa tiene que estar en su carpeta");
    if (f.internet.size() > masDirecciones || !std::ranges::all_of(f.internet, direccionBuena)) no("Pide una dirección de internet que no se acepta");
    f.cadaMinutos = std::clamp(f.cadaMinutos, minutosMenos, minutosMas);
    f.cadaSegundos = std::clamp(f.cadaSegundos, 0, segundosMas);
    return f;
}
}

bool idBuena(std::string_view t) { return solo(t, "-", letrasNombre); }
bool nombreDeIcono(std::string_view t) { return solo(t, "-.", letrasIcono, true); }

bool direccionBuena(std::string_view t) {
    constexpr std::string_view antes = "https://";
    if (t.size() > letrasDireccion || !t.starts_with(antes)) return false;
    t.remove_prefix(antes.size());
    const auto barra = t.find('/');
    if (barra == t.npos) return false;
    const auto sitio = t.substr(0, barra), camino = t.substr(barra);
    // Sin usuario ni puerto, porque "@" y ":" no entran. Lo último, letras: así no es un número de máquina.
    const auto punto = sitio.rfind('.');
    if (!solo(sitio, "-.", letrasSitio) || punto == sitio.npos || punto == 0 || sitio.contains("xn--") || sitio.contains("..")) return false;
    const auto fin = sitio.substr(punto + 1);
    if (fin.size() < 2 || !std::ranges::all_of(fin, [](char c) { return c >= 'a' && c <= 'z'; })) return false;
    static constexpr std::string_view deLaCasa[] = {"local", "localhost", "internal", "lan", "home"};
    if (std::ranges::contains(deLaCasa, fin)) return false;
    return std::ranges::all_of(camino, [](char c) { return c > ' ' && c < suprimir && !std::string_view("\"<>\\^`{|}").contains(c); });
}

std::string limpio(std::string_view t, size_t letras) {
    std::string r;
    for (size_t i = 0; i < t.size() && letras;) {
        size_t largo = 1;
        while (largo < bytesDeLetra && i + largo < t.size() && sigueLetra(t[i + largo])) ++largo;
        const auto letra = t.substr(i, largo);
        i += largo;
        if (invisible(letra)) continue;
        r += letra;
        --letras;
    }
    return r;
}

std::expected<Manifiesto, std::string> leerManifiesto(const fs::path &carpeta, const std::string &id) try {
    if (!idBuena(id)) return std::unexpected("El nombre de la carpeta va en minúsculas, sin espacios");
    const auto r = carpeta / "pieza.json";
    if (!fs::is_regular_file(fs::symlink_status(r)) || fs::file_size(r) > masManifiesto) return std::unexpected("No tiene pieza.json");
    const std::string t = leerEntero(r);
    if (muyHondo(t)) return std::unexpected("pieza.json no se entiende");
    Manifiesto f = entender(json::parse(t), id);
    if (!fs::is_regular_file(fs::symlink_status(carpeta / f.programa)) || !seEjecuta(carpeta / f.programa)) return std::unexpected("Falta su programa: " + f.programa);
    if (const auto que = leFalta(carpeta / f.programa); !que.empty()) return std::unexpected("Para usarla hay que instalar " + que);
    return f;
} catch (const json::exception &) { return std::unexpected("pieza.json no se entiende"); } catch (const std::exception &e) { return std::unexpected(e.what()); }

std::string copiarPieza(const fs::path &de, const fs::path &a) try {
    borrarPieza(a);
    fs::create_directories(a.parent_path());
    fs::create_directory(a);
    fs::permissions(a, fs::perms::owner_all);
    const auto que = adentro(de);
    if (que.size() > masArchivos) return "Tiene demasiados archivos";
    std::uintmax_t van = 0;
    for (const auto &[n, s] : que) {
        if (fs::is_directory(s)) { fs::create_directory(a / n); continue; }
        if (!fs::is_regular_file(s)) return "Adentro hay algo que no es un archivo común: " + limpio(n.string(), letrasNombre);
        if ((van += fs::file_size(de / n)) > masPieza) return "Pesa más de 20 MB";
        fs::copy_file(de / n, a / n);
        fs::permissions(a / n, seEjecuta(de / n) ? fs::perms::owner_read | fs::perms::owner_exec : fs::perms::owner_read);
    }
    for (const auto &[n, s] : que) if (fs::is_directory(s)) fs::permissions(a / n, fs::perms::owner_read | fs::perms::owner_exec);
    fs::permissions(a, fs::perms::owner_read | fs::perms::owner_exec);
    return "";
} catch (const fs::filesystem_error &e) { return std::string("No se pudo copiar: ") + e.code().message(); }

bool mismaPieza(const fs::path &a, const fs::path &b) try {
    const auto x = adentro(a), y = adentro(b);
    return std::ranges::equal(x, y, [&](const auto &p, const auto &q) {
        if (p.first != q.first || p.second.type() != q.second.type()) return false;
        if (fs::is_directory(p.second)) return true;
        return fs::is_regular_file(p.second) && seEjecuta(a / p.first) == seEjecuta(b / q.first) && fs::file_size(a / p.first) == fs::file_size(b / q.first) && leerEntero(a / p.first) == leerEntero(b / q.first);
    });
} catch (const fs::filesystem_error &) { return false; }

void borrarPieza(const fs::path &c) { // las copias no tienen permiso de escritura: se lo devuelve para poder borrarlas
    std::error_code e;
    if (!fs::is_directory(fs::symlink_status(c, e))) return;
    fs::permissions(c, fs::perms::owner_all, e);
    for (const auto &[n, s] : adentro(c)) if (fs::is_directory(s)) fs::permissions(c / n, fs::perms::owner_all, e);
    fs::remove_all(c, e);
}
}
