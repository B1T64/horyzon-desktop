// SPDX-License-Identifier: GPL-3.0-only
// Texto desde una captura: IDEA de Text Extractor / Frog y de end-4. Color: IDEA de hyprpicker; niri ya trae el selector.
// Tesseract se carga solo cuando se usa, así no ocupa memoria ni es obligatorio tenerlo.
#include "herramientas.hpp"
#include "enchufe.hpp"
#include <cmath>
#include <cstdio>
#include <dlfcn.h>
#include <filesystem>
#include <memory>
#include <poll.h>

namespace tero {
using nlohmann::json;
namespace fs = std::filesystem;
namespace {
json pedirNiri(int s, const json &que) {
    if (!escribir(s, que.dump() + "\n")) return {};
    std::string r;
    for (char c; read(s, &c, 1) == 1 && c != '\n';) r += c;
    return json::parse(r, nullptr, false);
}
bool nota(const Mandar &m, const char *titulo, const std::string &texto, const char *icono) { return m({{"hace", "nota"}, {"titulo", titulo}, {"texto", texto}, {"icono", icono}}); }

// Deja elegir un pedazo de pantalla y lo guarda. false = se canceló o tardó mucho.
bool recortar(const std::string &ruta) {
    const int ev = conectar(entorno("NIRI_SOCKET")), s = conectar(entorno("NIRI_SOCKET"));
    if (ev < 0 || s < 0) { // Hyprland: con las herramientas de siempre
        return std::system(("g=$(slurp) && grim -g \"$g\" '" + ruta + "'").c_str()) == 0;
    }
    escribir(ev, "\"EventStream\"\n");
    const json r = pedirNiri(s, {{"Action", {{"Screenshot", {{"show_pointer", false}, {"send_notification", false}, {"path", ruta}}}}}});
    if (!r.is_object() || !r.contains("Ok")) { std::fprintf(stderr, "tero: niri no abrió la captura: %s\n", r.dump().c_str()); return false; }
    Lineas l;
    bool listo = false;
    for (int seg = 0; !listo && seg < 120; ++seg) {
        pollfd p{ev, POLLIN, 0};
        if (poll(&p, 1, 1000) > 0 && !l.leer(ev, [&](std::string_view t) {
                const json e = json::parse(t, nullptr, false);
                if (e.is_object() && e.contains("ScreenshotCaptured")) listo = e["ScreenshotCaptured"].value("path", json()) == ruta;
            })) break;
    }
    close(ev); close(s);
    for (int i = 0; listo && !fs::exists(ruta) && i < 50; ++i) usleep(20'000); // niri avisa un instante antes de terminar de escribir
    return listo;
}
}

std::string leerTexto(const std::string &imagen, std::string &error) {
    void *lep = dlopen("libleptonica.so.6", RTLD_NOW | RTLD_GLOBAL), *tes = dlopen("libtesseract.so.5", RTLD_NOW);
    if (!lep || !tes) { error = "Falta instalar tesseract-ocr"; return ""; }
    const auto f = [&]<class T>(T *&d, void *l, const char *n) { return (d = reinterpret_cast<T *>(dlsym(l, n))) != nullptr; };
    void *(*leer)(const char *), *(*agrandar)(void *, float, float), *(*crear)();
    void (*tirar)(void **), (*borrar)(void *), (*imagenEs)(void *, void *), (*soltar)(const char *);
    int (*empezar)(void *, const char *, const char *);
    char *(*texto)(void *);
    if (!f(leer, lep, "pixRead") || !f(agrandar, lep, "pixScale") || !f(tirar, lep, "pixDestroy") || !f(crear, tes, "TessBaseAPICreate") || !f(borrar, tes, "TessBaseAPIDelete") ||
        !f(imagenEs, tes, "TessBaseAPISetImage2") || !f(empezar, tes, "TessBaseAPIInit3") || !f(texto, tes, "TessBaseAPIGetUTF8Text") || !f(soltar, tes, "TessDeleteText")) { error = "Esta versión de Tesseract no sirve"; return ""; }
    void *pix = leer(imagen.c_str());
    if (!pix) { error = "No pude abrir la captura"; return ""; }
    void *grande = agrandar(pix, 3, 3); // la letra de pantalla es chica para Tesseract
    void *api = crear();
    std::string r;
    if (empezar(api, nullptr, "spa+eng") != 0) error = "Falta el idioma: instalá tesseract-ocr-spa y tesseract-ocr-eng";
    else {
        imagenEs(api, grande ? grande : pix);
        if (char *t = texto(api)) { r = t; soltar(t); }
        while (!r.empty() && std::isspace((unsigned char)r.back())) r.pop_back();
        if (r.empty()) error = "No encontré texto ahí";
    }
    borrar(api);
    if (grande) tirar(&grande);
    tirar(&pix);
    return r;
}

int textoDePantalla(const Mandar &mandar) {
    const std::string ruta = entorno("XDG_RUNTIME_DIR") + "/tero-texto-" + std::to_string(getpid()) + ".png"; // en memoria, se borra enseguida
    mandar({{"hace", "sinImagen"}, {"dato", "si"}}); // la captura no tiene que quedar en el copiado
    const bool hay = recortar(ruta);
    std::string error, t;
    if (hay) t = leerTexto(ruta, error);
    std::error_code e;
    fs::remove(ruta, e);
    mandar({{"hace", "sinImagen"}, {"dato", "no"}});
    if (!hay) return 1;
    if (t.empty()) { nota(mandar, "Sin texto", error, "dialog-warning"); return 1; }
    mandar({{"hace", "copiar"}, {"texto", t}});
    nota(mandar, "Texto copiado", t.substr(0, 200), "edit-copy");
    return 0;
}

int colorDePantalla(const Mandar &mandar) {
    const int s = conectar(entorno("NIRI_SOCKET"));
    if (s < 0) return std::system("hyprpicker -a") == 0 ? 0 : 1;
    const json r = pedirNiri(s, "PickColor");
    try {
        const auto &c = r.at("Ok").at("PickedColor").at("rgb");
        char t[8];
        std::snprintf(t, sizeof t, "#%02x%02x%02x", int(std::lround(c[0].get<double>() * 255)), int(std::lround(c[1].get<double>() * 255)), int(std::lround(c[2].get<double>() * 255)));
        mandar({{"hace", "copiar"}, {"texto", t}});
        nota(mandar, "Color copiado", t, "color-select-symbolic");
        return 0;
    } catch (const json::exception &) { return 1; } // se canceló
}
}
