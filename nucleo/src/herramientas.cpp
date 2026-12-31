// SPDX-License-Identifier: GPL-3.0-only
// Texto desde una captura: IDEA de Text Extractor / Frog y de end-4. Color: IDEA de hyprpicker; niri ya trae el selector.
// Tesseract se carga solo cuando se usa, así no ocupa memoria ni es obligatorio tenerlo.
#include "herramientas.hpp"
#include "enchufe.hpp"
#include <cmath>
#include <csignal>
#include <cstdio>
#include <dlfcn.h>
#include <filesystem>
#include <initializer_list>
#include <memory>
#include <poll.h>
#include <spawn.h>
#include <sys/wait.h>
#include <vector>

namespace horyzon {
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

// Sin std::system: los datos van como argumentos y nunca se mezclan con el texto de una orden.
int correr(std::initializer_list<const char *> orden) {
    std::signal(SIGCHLD, SIG_DFL); // con SIG_IGN (ver main) no se puede saber cómo terminó
    std::vector<char *> a;
    for (const char *x : orden) a.push_back(const_cast<char *>(x));
    a.push_back(nullptr);
    pid_t p = 0;
    int r = 0;
    if (posix_spawnp(&p, a[0], nullptr, nullptr, a.data(), environ)) return -1;
    while (waitpid(p, &r, 0) < 0) if (errno != EINTR) return -1;
    return WIFEXITED(r) ? WEXITSTATUS(r) : -1;
}

// Deja elegir un pedazo de pantalla y lo guarda. false = se canceló o tardó mucho.
bool recortar(const std::string &ruta) {
    const int ev = conectar(entorno("NIRI_SOCKET")), s = conectar(entorno("NIRI_SOCKET"));
    if (ev < 0 || s < 0) { // Hyprland: con las herramientas de siempre
        return correr({"sh", "-c", R"(g=$(slurp) && grim -g "$g" "$1")", "horyzon", ruta.c_str()}) == 0;
    }
    escribir(ev, "\"EventStream\"\n");
    const json r = pedirNiri(s, {{"Action", {{"Screenshot", {{"show_pointer", false}, {"send_notification", false}, {"path", ruta}}}}}});
    if (!r.is_object() || !r.contains("Ok")) { std::fprintf(stderr, "horyzon: niri no abrió la captura: %s\n", r.dump().c_str()); return false; }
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

// IDEA de "screen-toolkit" (Noctalia): el mismo recorte sirve para un código QR. zbar también se carga solo al usarlo.
std::string leerQr(const std::string &imagen) {
    void *lep = dlopen("libleptonica.so.6", RTLD_NOW | RTLD_GLOBAL), *zb = dlopen("libzbar.so.0", RTLD_NOW);
    if (!lep || !zb) return "";
    const auto f = [&]<class T>(T *&d, void *l, const char *n) { return (d = reinterpret_cast<T *>(dlsym(l, n))) != nullptr; };
    void *(*leer)(const char *), *(*gris)(void *, int), (*tirar)(void **), *(*lector)(), (*sinLector)(void *), *(*crear)(), (*borrar)(void *);
    int (*ancho)(void *), (*alto)(void *), (*punto)(void *, int, int, unsigned *), (*ajuste)(void *, int, int, int), (*mirar)(void *, void *);
    void (*formato)(void *, unsigned long), (*medida)(void *, unsigned, unsigned), (*datos)(void *, const void *, unsigned long, void (*)(void *));
    const void *(*primero)(const void *);
    const char *(*texto)(const void *);
    if (!f(leer, lep, "pixRead") || !f(gris, lep, "pixConvertTo8") || !f(tirar, lep, "pixDestroy") || !f(ancho, lep, "pixGetWidth") || !f(alto, lep, "pixGetHeight") || !f(punto, lep, "pixGetPixel") ||
        !f(lector, zb, "zbar_image_scanner_create") || !f(sinLector, zb, "zbar_image_scanner_destroy") || !f(ajuste, zb, "zbar_image_scanner_set_config") || !f(mirar, zb, "zbar_scan_image") ||
        !f(crear, zb, "zbar_image_create") || !f(borrar, zb, "zbar_image_destroy") || !f(formato, zb, "zbar_image_set_format") || !f(medida, zb, "zbar_image_set_size") || !f(datos, zb, "zbar_image_set_data") ||
        !f(primero, zb, "zbar_image_first_symbol") || !f(texto, zb, "zbar_symbol_get_data")) return "";
    void *p = leer(imagen.c_str()), *g = p ? gris(p, 0) : nullptr;
    std::string r;
    if (g) {
        const int w = ancho(g), h = alto(g);
        std::string b(size_t(w) * h, '\0');
        for (int y = 0; y < h; ++y) for (int x = 0; x < w; ++x) { unsigned v = 0; punto(g, x, y, &v); b[size_t(y) * w + x] = char(v); }
        void *l = lector(), *i = crear();
        ajuste(l, 0, 0, 0);  // ninguno...
        ajuste(l, 64, 0, 1); // ...salvo QR: los de barras se confunden con texto
        ajuste(l, 64, 4, 1); // los bytes tal cual: si no, adivina el idioma y rompe la ñ
        formato(i, 'Y' | '8' << 8 | '0' << 16 | '0' << 24);
        medida(i, w, h);
        datos(i, b.data(), b.size(), nullptr);
        if (mirar(l, i) > 0) if (const void *s = primero(i)) r = texto(s);
        borrar(i);
        sinLector(l);
        tirar(&g);
    }
    if (p) tirar(&p);
    return r;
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
    const std::string ruta = entorno("XDG_RUNTIME_DIR") + "/horyzon-texto-" + std::to_string(getpid()) + ".png"; // en memoria, se borra enseguida
    mandar({{"hace", "sinImagen"}, {"dato", "si"}}); // la captura no tiene que quedar en el copiado
    const bool hay = recortar(ruta);
    std::string error, t;
    const bool qr = hay && !(t = leerQr(ruta)).empty();
    if (hay && !qr) t = leerTexto(ruta, error);
    std::error_code e;
    fs::remove(ruta, e);
    mandar({{"hace", "sinImagen"}, {"dato", "no"}});
    if (!hay) return 1;
    if (t.empty()) { nota(mandar, "Sin texto", error, "dialog-warning"); return 1; }
    mandar({{"hace", "copiar"}, {"texto", t}});
    nota(mandar, qr ? "Código QR copiado" : "Texto copiado", t.substr(0, 200), "edit-copy");
    return 0;
}

int colorDePantalla(const Mandar &mandar) {
    const int s = conectar(entorno("NIRI_SOCKET"));
    if (s < 0) return correr({"hyprpicker", "-a"}) == 0 ? 0 : 1;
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
